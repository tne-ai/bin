Subject: p-cpo12 leaves app-build branches behind

p-cpo12-build-compass-application pushes a branch named app-build/<app>-pr0 for every build run and never deletes it. On tne-plugins I found 8 leftover branches from the June 2026 a-crm1-customer-crm runs, all generated TNE-CONTEXT files that main scrubbed in #2843, and I deleted them. Their old tips are saved in bin TNE-CONTEXT/a-crm1-branch-delete-20261226.txt.

Suggestion: add a cleanup step to p-cpo12 that deletes the branch once its PR0 merges or closes, or after N days with no PR. Can you take that?
