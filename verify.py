#!/usr/bin/env python3
"""permit-to-work: Start is refused, naming what is missing, until each isolation is confirmed and someone other than the requester signs."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "tools"))
from appplayer import AppPlayer  # noqa: E402
from mcpclient import Server  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SERVER = os.path.join(HERE, "permit_server")
CAP = os.path.join(HERE, "captures")
SERVER_ID = "com.makemind.sample.permit_to_work"

# The rule, over MCP, before any screen.
with Server(["dart", "run", "bin/server.dart"], cwd=SERVER) as s:
    r = s.call("permit.start")
    assert r["missingCount"] == 3 and not r["started"], r
    assert s.call("permit.sign", {"by": "Omar"})["notice"].startswith("refused: Omar asked")
    typo = s.call("permit.isolate", {"isolation": "power off at MCC4", "by": "Lena (electrician)"})
    assert typo["notice"].startswith("refused:") and typo["missingCount"] == 3, typo
    own = s.call("permit.isolate", {"isolation": "power off at MCC-4", "by": "Omar"})
    assert own["notice"].startswith("refused: Omar asked") and own["missingCount"] == 3, own
    s.call("permit.isolate", {"isolation": "power off at MCC-4", "by": "Lena (electrician)"})
    s.call("permit.isolate", {"isolation": "suction valve V-12 closed", "by": "Sam (fitter)"})
    r = s.call("permit.start")
    assert r["notice"] == "refused: permit not signed", r
    s.call("permit.sign", {"by": "Kaur (supervisor)"})
    assert s.call("permit.start")["started"] is True

# The same across two screens. Every wait names text the step before could
# not have left on screen.
ap = AppPlayer()
ap.register_server(SERVER_ID, "Permit to Work", server_dir=SERVER)
ap.restart()
ap.open_server(SERVER_ID)
ap.wait_text("PERMIT TO WORK")
ap.wait_text("NOT STARTED")
ap.tap("Start work")
ap.wait_text('refused: isolation "power off at MCC-4" not confirmed')
ap.expect_painted("permit not signed", min_pixels=10)
ap.shot(f"{CAP}/01_start_refused_with_what_is_missing.png")
ap.tap("Electrician confirms power off")
ap.wait_text("power off at MCC-4 · confirmed by Lena (electrician)")
ap.tap("Fitter confirms valve closed")
ap.wait_text("suction valve V-12 closed · confirmed by Sam (fitter)")
ap.tap("Go to signing →")
ap.wait_text("Supervisor Kaur signs")
ap.tap("Omar signs")
ap.wait_text("refused: Omar asked for the work and cannot sign its permit")
ap.tap("Supervisor Kaur signs")
ap.wait_text("permit signed by Kaur (supervisor)")
ap.tap("← Back to start")
ap.wait_text("Electrician confirms power off")
ap.wait_text("Start work")             # mid-transition the row can be found before this button
ap.tap("Start work")
ap.wait_text("work started by Omar")
ap.expect_painted("WORK IN PROGRESS")
ap.shot(f"{CAP}/02_started_after_both_isolations_and_a_signature.png")
print("permit-to-work: Start refused naming three gaps; the requester could not sign; after both isolations and the supervisor's signature, work started")
