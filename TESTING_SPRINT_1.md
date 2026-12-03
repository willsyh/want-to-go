# Sprint 1 Automated Testing Summary

Test account: wtgo.test.male@gmail.com
Generated: 2026-06-22T07:38:20.408560Z UTC

| Test case ID | Feature | Steps | Expected result | Actual result | Status |
| --- | --- | --- | --- | --- | --- |
| TC-S1-001 | Register | Sign out any current session. If the dedicated test account cannot log in, register it with the required profile data. | The dedicated test account exists and no personal account is used. | Dedicated account ready via login for wtgo.test.male@gmail.com | PASS |
| TC-S1-002 | Login | Log in with the dedicated test account credentials. | Supabase Auth has an active session for the test account. | Logged in as wtgo.test.male@gmail.com | PASS |
| TC-S1-003 | Profile | Load the profile row for the dedicated test account. | Profile contains the expected full name, email, and gender. | Profile loaded for Want To Go Tester | PASS |
| TC-S1-004 | Username display | Read the username stored on the test profile. | A non-empty username is available for display. | Username display value @wanttogotester6870 | PASS |
| TC-S1-005 | Theme settings | Save Light, Dark, and System theme modes in preferences. | The selected theme mode persists in shared preferences. | Theme preferences persisted for light, dark, and system | PASS |
| TC-S1-006 | OpenStreetMap place search | Search OpenStreetMap/Nominatim for a known destination. | At least one place suggestion with coordinates is returned. | Found 2 OSM suggestions; first is Monumen Nasional | PASS |
| TC-S1-007 | Create destination | Create a planned destination for the dedicated test account using a unique name. | A new planned destination ID is returned. | Created destination 74f03622-9a80-4690-a335-9ba97b499e95 named WTG Sprint 1 1782113897238 | PASS |
| TC-S1-008 | Pick date and time | Fetch the created destination and inspect visit_datetime. | The selected date and time are saved. | Saved visit date/time 2026-07-06T10:38:17.238275+00:00 | PASS |
| TC-S1-009 | Budget preset/custom | Verify the preset budget on create, then update the plan with a custom budget. | Budget is saved and can be changed to a custom value. | Preset Rp 100.000 changed to custom Rp 175.000 | PASS |
| TC-S1-010 | Things To Do dynamic add/delete | Create two activities, then delete one and add another. | The final activity list reflects add and delete changes. | Activities synced: Book train ticket, Try local food | PASS |
| TC-S1-011 | Home upcoming plans | Fetch all destinations and filter planned destinations. | The new destination appears as an upcoming planned item. | Upcoming plans include WTG Sprint 1 1782113897238 | PASS |
| TC-S1-012 | Destination detail | Fetch destination detail by ID. | The detail response contains the created destination fields. | Loaded detail for WTG Sprint 1 1782113897238 | PASS |
| TC-S1-013 | Edit plan | Update the destination name, memo, date/time, and budget. | The destination detail reflects the edited plan. | Edited destination now named WTG Sprint 1 1782113897238 Edited | PASS |
| TC-S1-014 | Complete destination | Mark the destination as completed. | Destination status changes to completed. | Destination marked completed at 2026-06-22T07:38:19.46468+00:00 | PASS |
| TC-S1-015 | Rating | Read the completed destination rating. | The saved rating is 5. | Rating saved as 5 | PASS |
| TC-S1-016 | Memory note | Read the completed destination memory note. | The saved memory note is present. | Memory note saved: Sprint 1 memory note | PASS |
| TC-S1-017 | History completed memories | Fetch all destinations and filter completed memories. | The completed destination appears in history. | History includes completed memory WTG Sprint 1 1782113897238 Edited | PASS |
| TC-S1-018 | Budget Insights | Fetch destinations with budgets and calculate key insight inputs. | Budget data includes the completed test destination and supports summary calculations. | Budget insight source data contains 1 budgeted destinations; total=225000.0 | PASS |
