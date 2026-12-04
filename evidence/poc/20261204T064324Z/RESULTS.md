| # | Injected misconfiguration | Blocked? | Blocking gate | Evidence |
|---|---|---|---|---|
| 1 | Engineer shortens WORM log retention to 30 days | yes | tofu test (security-control assertions) | case-1.log |
| 2 | Network team turns on TGW auto-accept (any attachment joins) | yes | tofu test (security-control assertions) | case-2.log |
| 3 | Someone disables log-bucket public access block | yes | tofu test (security-control assertions) | case-3.log |
| 4 | Region guardrail widened to us-east-1 (data residency breach) | yes | tofu test (security-control assertions) | case-4.log |
| 5 | Firewall default changed from DROP to PASS | yes | tofu test (security-control assertions) | case-5.log |
blocked=5/5
