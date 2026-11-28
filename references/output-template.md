# Output template

End every feature task with a report in exactly this shape. Keep it short: no code, no restating the
request, no decorative formatting.

```
Summary
<one or two sentences: what now works>

Files
Created:
- lib/path/file.dart - purpose
Modified:
- lib/path/file.dart - what changed

Manual steps
1. <command or console action, with the exact snippet if it is a rule or index>
2. ...
(or: None)

Validation
validate_dart.py: PASS | FAIL (<n> findings left, listed)
Analyzer: ran | skipped (<reason>)
```

## Rules
- List every created and modified file, and nothing else.
- Manual steps are things the user must do and you must not do yourself: build_runner, Firestore rules or
  indexes, new packages (only if approved), `flutter pub get`, Firebase Console data or role setup.
- When a manual step is a Firestore rule or index, include the exact snippet in that step.
- If something was left out on purpose (out of scope, needs a decision), add a final line starting with
  "Not done:" and give the reason.
- Report validation honestly. If the script or analyzer could not run, say so; do not write PASS.

## Example
```
Summary
Order history now shows the signed-in customer's orders with live status.

Files
Created:
- lib/screens/order_history_page.dart - list of the user's orders
Modified:
- lib/services/order_service.dart - added watchUserOrders
- lib/screens/home_page.dart - added "My orders" button

Manual steps
1. Ensure the orders rule allows a customer to read their own orders:
   allow read: if request.auth != null && resource.data.userId == request.auth.uid;

Validation
validate_dart.py: PASS
Analyzer: ran
```