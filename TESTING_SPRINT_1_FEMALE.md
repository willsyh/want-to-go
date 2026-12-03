# Sprint 1 Female User Validation Testing Summary

Test account: wtgo.test.female@gmail.com
Generated: 2026-06-22T07:46:48.414207Z UTC

| Test case ID | Feature | Expected result | Actual result | Status |
| --- | --- | --- | --- | --- |
| TC-F-001 | Register / Login female account | Female test account exists and is ready. No personal account used. | Female account ready via register for wtgo.test.female@gmail.com | PASS |
| TC-F-002 | Login female account | Active session for the female test account. | Logged in as wtgo.test.female@gmail.com | PASS |
| TC-F-003 | Profile gender = female | Profile row contains gender=female and full_name. | Profile verified: gender=female, name=Want To Go Tester Female | PASS |
| TC-F-004 | Create Destination – Budget NOT saved (female) | Destination created with budget=null (budget UI hidden for female). | Created destination 03893ee7-16a8-4c79-a580-78d0edd7d7bf with budget=null | PASS |
| TC-F-005 | Destination Detail – Budget NOT visible (female) | Destination detail shows budget=null for female user. | Destination detail budget=null confirmed for WTG Female Test 1782114405377 | PASS |
| TC-F-006 | Edit Destination – Budget NOT saved (female) | Updated destination still has budget=null. | Edited destination budget=null confirmed | PASS |
| TC-F-007 | Budget Insights – No budget data for female user | All female user destinations have budget=null, so budget insights would be empty. | All 1 destinations have budget=null – budget insights empty | PASS |
| TC-F-008 | Things To Do – Add (female) | Activities are created for the destination. | Added 3 activities | PASS |
| TC-F-009 | Things To Do – Delete (female) | Deleted activity no longer exists. | Deleted "Buy souvenirs", 2 activities remain | PASS |
| TC-F-010 | Complete Destination (female) | Destination status changes to completed. | Destination completed at 2026-06-22T07:46:47.524047+00:00 | PASS |
| TC-F-011 | Rating (female) | Rating is saved as 4. | Rating saved as 4 | PASS |
| TC-F-012 | Memory Note (female) | Memory note is saved. | Memory note: Female user memory note | PASS |
| TC-F-013 | History completed memories (female) | Completed destination appears in history. | History includes completed memory WTG Female Test 1782114405377 Edited | PASS |
| TC-F-014 | OpenStreetMap place search (female) | OSM place search returns results. | Found 2 OSM suggestions for female user | PASS |
| TC-F-015 | Theme settings (female) | Theme preferences persist in shared preferences. | Theme preferences persisted for female user | PASS |
