import 'dart:convert';
import 'dart:io';

import 'package:mcp_server/mcp_server.dart';

import 'serve_bundle.dart';

/// permit_server — a permit to work on a pump: isolate, sign, start.
///
/// The pump may only be opened once its power and its suction valve are
/// isolated, each confirmed by the person who did it, and the permit is signed
/// by someone other than the person asking to do the work. A "start work"
/// button that is merely greyed out hides the reason; here Start is always
/// pressable and a refusal names every condition still missing.
void main(List<String> args) async {
  // Relative paths below are the server folder's, wherever the server is started from.
  Directory.current = File.fromUri(Platform.script).parent.parent;
  const config = McpServerConfig(
    name: 'Permit to Work',
    version: '1.0.1',
    capabilities: ServerCapabilities(
      tools: ToolsCapability(listChanged: true),
      resources: ResourcesCapability(listChanged: true),
    ),
  );
  final server = McpServer.createServer(config);
  PermitServer(server).register();
  registerBundleUi(server, '../permit_to_work.mbd');
  final transport = McpServer.createStdioTransport().get();
  server.connect(transport);
  // A stdio server lives as long as its client: when the client closes
  // the connection, the process ends with it.
  await transport.onClose;
  exit(0);
}

class PermitServer {
  PermitServer(this.server);

  final Server server;

  static const _requester = 'Omar';
  final _isolated = <String, String>{}; // isolation -> confirmed by
  String? _signedBy;
  var _started = false;

  static const _isolations = ['power off at MCC-4', 'suction valve V-12 closed'];

  List<String> get _missing => [
        for (final i in _isolations)
          if (!_isolated.containsKey(i)) 'isolation "$i" not confirmed',
        if (_signedBy == null) 'permit not signed',
      ];

  void register() {
    server.addTool(
      name: 'permit.state',
      description: 'The isolations, the signature and whether work has started',
      inputSchema: const {'type': 'object', 'properties': {}},
      handler: (args) async => _state(),
    );

    server.addTool(
      name: 'permit.isolate',
      description: 'Confirm an isolation, as the person who made it',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'isolation': {'type': 'string'},
          'by': {'type': 'string'},
        },
        'required': ['isolation', 'by'],
      },
      handler: (args) async {
        final i = args['isolation'] as String;
        final by = args['by'] as String;
        if (!_isolations.contains(i)) {
          return _state(notice: 'refused: "$i" is not an isolation on this permit');
        }
        if (by.startsWith(_requester)) {
          // The person who will open the pump does not vouch for its isolation.
          return _state(notice: 'refused: $by asked for the work and cannot confirm its isolations');
        }
        _isolated[i] = by;
        return _state(notice: '$i · confirmed by $by');
      },
    );

    server.addTool(
      name: 'permit.sign',
      description: 'Sign the permit',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'by': {'type': 'string'},
        },
        'required': ['by'],
      },
      handler: (args) async {
        final by = args['by'] as String;
        if (by == _requester) {
          return _state(notice: 'refused: $by asked for the work and cannot sign its permit');
        }
        _signedBy = by;
        return _state(notice: 'permit signed by $by');
      },
    );

    server.addTool(
      name: 'permit.start',
      description: 'Start the work',
      inputSchema: const {'type': 'object', 'properties': {}},
      handler: (args) async {
        final missing = _missing;
        if (missing.isNotEmpty) {
          return _state(notice: 'refused: ${missing.join(' · ')}');
        }
        _started = true;
        return _state(notice: 'work started by $_requester');
      },
    );
  }

  CallToolResult _state({String notice = ''}) => CallToolResult(content: [
        TextContent(
          text: jsonEncode({
            'rows': [
              for (final i in _isolations)
                {'isolation': i, 'by': _isolated[i] == null ? 'not confirmed' : 'confirmed by ${_isolated[i]}'}
            ],
            'signature': _signedBy == null ? 'not signed' : 'signed by $_signedBy',
            'status': _started ? 'WORK IN PROGRESS' : 'NOT STARTED',
            'started': _started,
            'missingCount': _missing.length,
            'requester': 'requested by $_requester · pump P-3 seal change',
            'notice': notice,
          }),
        )
      ]);
}
