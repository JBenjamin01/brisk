# Security model

## Threats considered

| Threat | Mitigation |
|---|---|
| A stranger lists or reads other households. | Households are readable only by members; `households` cannot be listed. |
| Someone guesses a join code. | 8 characters from a 31-symbol alphabet ≈ 8.5 × 10¹¹ combinations; `joinCodes` can be read only by exact id, never listed. Codes can be rotated. |
| A member writes malformed data. | Rules validate field types, lengths and ranges on every write. |
| A member impersonates another member's start. | `starts.uid` must equal `request.auth.uid`. |
| Abuse of the public Firebase config. | The config is not a secret and is committed ([ADR-0006](../adr/0006-commit-firebase-client-config.md)); the API key is restricted to the app's package and signing certificate, and data access is governed by the rules. |
| Lost signing key. | Keystore stored outside the repo, backed up privately; CI receives it as an encrypted secret. |

## Firestore rules (outline)

```
isSignedIn()            := request.auth != null
isMember(hid)           := exists(/households/$(hid)/members/$(request.auth.uid))

joinCodes/{code}
  get:    isSignedIn()
  list:   false
  create: isSignedIn() && creating the household in the same batch
  delete: isMember(resource.data.householdId)

households/{hid}
  get, update: isMember(hid)
  create:      isSignedIn() && createdBy == uid
  list, delete: false

households/{hid}/members/{uid}
  read:   isMember(hid)
  create: uid == request.auth.uid && joinCode == households/{hid}.joinCode
  update: uid == request.auth.uid  (display name only)
  delete: uid == request.auth.uid

households/{hid}/photos/{id}
  read:   isMember(hid)
  write:  isMember(hid) && (id == "household" || id == "member_" + uid)
          && data is bytes <= 100 KiB && updatedBy == uid

households/{hid}/cars/{carId}            read/write: isMember(hid) + schema validation
households/{hid}/cars/{carId}/starts/{s} read/create/delete: isMember(hid); uid == request.auth.uid
households/{hid}/services/{s}            read/create/delete: isMember(hid); uid == request.auth.uid;
                                         car must exist; known kind; values in range; never updated
households/{hid}/servicePlans/{c_k}      read/write/delete: isMember(hid); id == carId + "_" + kind;
                                         car must exist; 1–60 months and/or 100–100,000 km
```

The full rules live in `firestore.rules` and are covered by emulator tests in `firestore-tests/`.

## Privacy

Only a self-chosen display name and, if the person adds them, small profile photos are stored. No
email, phone number, contacts or location. Photos are re-encoded on the phone before upload, which drops
their metadata (camera, GPS); only the household's members can read them, and leaving the household
deletes your own. Maintenance entries hold dates, odometer readings, costs and notes about the
household's cars, readable only by its members.
Anonymous accounts are per device; reinstalling the app means joining again with the code.
