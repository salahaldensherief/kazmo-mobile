# Dashboard screen index

**Coverage:** 36 routes from `dashboard-board/board/inventory.md`. The component set has 27 components and 108 component artboards. **No dashboard screen artboards exist yet**; every route below is marked `NOT BUILT`. The component definitions are in `04-components/dashboard.md`.

Component codes are those used in `dashboard-board/board/coverage.md`. `NOT BUILT` means a screen artboard is missing, not that the route is absent.

| # | Screen | Route | Components | Gaps | Screen artboard |
|---:|---|---|---|---|---|
| 1 | Login | `/login` | TB, FI, BT, AL, TS, SK | none | **NOT BUILT** |
| 2 | Access loading | `/access-loading` | SK, ES, ER, BT | none | **NOT BUILT** |
| 3 | Onboarding | `/onboarding` | TB, FI, SE, TG, BT, DL, AL, TS, SK | `KazmoStepper`, `KazmoLocationPicker`, `KazmoImageUploader` | **NOT BUILT** |
| 4 | KYC pending | `/kyc-pending` | TB, SC, ES, ER, AL, BT, TS | none | **NOT BUILT** |
| 5 | Profile | `/profile` | TB, AV, FI, TG, BT, AL, TS, SK | `KazmoImageUploader` for avatar | **NOT BUILT** |
| 6 | 404 | `router error` | ES, ER, BT | none | **NOT BUILT** |
| 7 | Lounge dashboard | `/lounge-admin/dashboard` | TB, NV, ST, DT, DF, ES, ER, SK, AL, TS | `KazmoChart` | **NOT BUILT** |
| 8 | Live operations | `/lounge-admin/live-operations` | TB, NV, DT, TL, PG, SC, MD, BT, DL, DR, DF, TF, TS, AL, ES, ER, SK | `KazmoFileViewer` (receipt), `KazmoFileUploader` (proof), `KazmoMenu` | **NOT BUILT** |
| 9 | Offline cashier | `/lounge-admin/offline-cashier` | TB, NV, DT, TL, SC, BT, DL, AL, TS, ES, ER, SK, PG | `KazmoMenu`, `KazmoSyncStatus` | **NOT BUILT** |
| 10 | Shifts | `/lounge-admin/shifts` | TB, NV, DT, TL, PG, SC, MD, DL, DR, ST, DF, ES, ER, SK | `KazmoMenu`, shift timeline visual | **NOT BUILT** |
| 11 | Rooms | `/lounge-admin/rooms` | TB, NV, DT, TL, PG, BT, DL, FI, SE, TG, MD, SC, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 12 | Extras | `/lounge-admin/extras` | TB, NV, DT, TL, PG, BT, DL, FI, SE, TG, MD, SC, ES, ER, SK | `KazmoMenu`, `KazmoImageUploader` (item photo) | **NOT BUILT** |
| 13 | Pricing | `/lounge-admin/pricing` | TB, NV, FI, SE, MD, BT, DL, DR, AL, TS, SC, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 14 | Reports | `/lounge-admin/reports` | TB, NV, ST, DT, TL, PG, DF, ES, ER, SK | `KazmoChart` | **NOT BUILT** |
| 15 | Payouts | `/lounge-admin/payouts` | TB, NV, ST, DT, TL, PG, SC, MD, DL, DR, AL, TS, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader`, `KazmoMenu` | **NOT BUILT** |
| 16 | Audit | `/lounge-admin/audit` | TB, NV, DT, TL, PG, DF, DR, AC, SC, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 17 | Reviews | `/lounge-admin/reviews` | TB, NV, DT, TL, PG, SC, AV, DL, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 18 | Marketing | `/lounge-admin/marketing` | TB, NV, DT, TL, PG, SC, BT, DL, FI, SE, DF, ES, ER, SK | `KazmoMenu`, `KazmoImageUploader` | **NOT BUILT** |
| 19 | Tournaments | `/lounge-admin/tournaments` | TB, NV, DT, TL, PG, SC, MD, BT, DL, DR, DF, SE, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader`, `KazmoMenu`, bracket view | **NOT BUILT** |
| 20 | Lounge profile | `/lounge-admin/profile` | TB, NV, FI, SE, TG, BT, AL, TS, SK, ER | `KazmoLocationPicker`, `KazmoImageUploader` | **NOT BUILT** |
| 21 | Support | `/lounge-admin/support` | TB, NV, FI, SE, BT, DL, AL, TS, ES, ER, SK | `KazmoFileUploader` for attachments | **NOT BUILT** |
| 22 | Knowledge | `/lounge-admin/knowledge` | TB, NV, SR, ES, ER, SK, DT | none | **NOT BUILT** |
| 23 | Super overview | `/super-admin/dashboard` | TB, NV, ST, DT, ES, ER, SK, AL | `KazmoChart` | **NOT BUILT** |
| 24 | Lounges | `/super-admin/lounges` | TB, NV, DT, TL, PG, SC, BT, DL, FI, SE, TG, ES, ER, SK | `KazmoMenu`, `KazmoLocationPicker`, `KazmoImageUploader` | **NOT BUILT** |
| 25 | Users | `/super-admin/users` | TB, NV, DT, TL, PG, SC, AV, BT, DL, FI, SE, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 26 | Categories | `/super-admin/categories` | TB, NV, DT, TL, PG, BT, DL, FI, SE, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 27 | Platform marketing | `/super-admin/marketing` | TB, NV, DT, TL, PG, SC, BT, DL, FI, SE, DF, ES, ER, SK | `KazmoMenu`, `KazmoImageUploader` | **NOT BUILT** |
| 28 | Platform payouts | `/super-admin/payouts` | TB, NV, ST, DT, TL, PG, SC, MD, DL, DR, AL, TS, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader`, `KazmoMenu` | **NOT BUILT** |
| 29 | KYC reviews | `/super-admin/kyc` | TB, NV, DT, TL, PG, SC, DR, BT, DL, FI, SE, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader` | **NOT BUILT** |
| 30 | Loyalty | `/super-admin/loyalty` | TB, NV, SG, TAB, DT, TL, PG, ST, BT, DL, FI, SE, TG, ES, ER, SK | `KazmoMenu` | **NOT BUILT** |
| 31 | Platform tournaments | `/super-admin/tournaments` | TB, NV, DT, TL, PG, SC, MD, BT, DL, DR, DF, SE, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader`, `KazmoMenu`, bracket view | **NOT BUILT** |
| 32 | Support settings | `/super-admin/support-settings` | TB, NV, FI, SE, TG, BT, AL, TS, SK, ER | none | **NOT BUILT** |
| 33 | Policies | `/super-admin/policies` | TB, NV, FI, SE, BT, DL, AL, ES, ER, SK | `KazmoRichTextEditor` | **NOT BUILT** |
| 34 | FAQs | `/super-admin/faqs` | TB, NV, DT, TL, PG, BT, DL, FI, SE, ES, ER, SK | `KazmoRichTextEditor`, `KazmoMenu` | **NOT BUILT** |
| 35 | Tickets | `/super-admin/tickets` | TB, NV, DT, TL, PG, SC, DR, DL, FI, BT, ES, ER, SK | `KazmoFileViewer`, `KazmoFileUploader`, `KazmoMenu` | **NOT BUILT** |
| 36 | System settings | `/super-admin/system-settings` | TB, NV, FI, SE, TG, BT, AL, TS, SK, ER | none | **NOT BUILT** |

## What exists

- 27 component specs and 108 component artboards live under `dashboard-board/board/components/`.
- The 36 route surfaces are mapped in `dashboard-board/board/coverage.md`.
- The 10 screen-pass gaps are named in that coverage file; they are not in the 27-component set yet.
- Dashboard screen build is not scheduled in `07-build-plan.md` until screen artboards exist.

