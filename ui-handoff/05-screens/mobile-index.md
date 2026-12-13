# Mobile screen index

**Coverage:** 36 primary screens; each has AR/EN and light/dark exports. The board has **320 1x exports** including 176 state exports. Every screen is listed below with its artboard pattern, state families and component codes. The full component definitions are in `04-components/mobile.md`.

Artboard pattern: `design/screens/{ar,en}/<screen>-{light,dark}.png`. State exports: `design/screens/states/<screen>-<state>-{light,dark}.png` (some also have an `-en` copy).

Code legend: `AB` AppBar · `BT` Button · `CD` Card · `TF` TextField · `ST` StatusPill · `CH` Chip · `BN` BottomNav · `LR` ListRow · `ES` EmptyState · `ER` ErrorState · `SK` Skeleton · `DL` Dialog · `SH` Sheet · `TO` Toast · `SG` Segmented · `TB` Tabs · `AV` Avatar · `MD` MoneyDisplay · `SR` SearchField · `SUM` SummaryRow · `FT` FooterBar · `BR` BrandLockup · `TI` TierCard · `LC` LoungeCard · `STT` StatTile · `SHARE` ShareCard.

| # | Screen | Artboard path | State families | Components |
|---:|---|---|---|---|
| 1 | Splash | `design/screens/{ar,en}/splash-{light,dark}.png` | — | BR |
| 2 | Onboarding | `design/screens/{ar,en}/onboarding-{light,dark}.png` | — | BR, SD, BT |
| 3 | Sign in | `design/screens/{ar,en}/sign-in-{light,dark}.png` | session-expired | BR, TF, BT, CD, ES |
| 4 | Sign up | `design/screens/{ar,en}/sign-up-{light,dark}.png` | — | BR, TF, BT, CD |
| 5 | Verify OTP | `design/screens/{ar,en}/verify-otp-{light,dark}.png` | — | BR, OTP, BT, ER |
| 6 | Complete profile | `design/screens/{ar,en}/complete-profile-{light,dark}.png` | — | BR, AV, TF, BT, ES |
| 7 | Banned account | `design/screens/{ar,en}/banned-account-{light,dark}.png` | — | ES, BT, BR |
| 8 | Maintenance | `design/screens/{ar,en}/maintenance-{light,dark}.png` | — | ER, BT, BR |
| 9 | Force update | `design/screens/{ar,en}/force-update-{light,dark}.png` | — | ER, BT, BR |
| 10 | Home | `design/screens/{ar,en}/home-{light,dark}.png` | error, loading, offline | SR, CH, LC, LB, CD, ST, MD, AV, BN, ES, ER, SK (AB on error only) |
| 11 | Search | `design/screens/{ar,en}/search-{light,dark}.png` | empty, error, filter, loading | SR, CH, LC (horizontal), SG, SH, CD, MD, ES, ER, SK |
| 12 | Lounge details | `design/screens/{ar,en}/lounge-details-{light,dark}.png` | closed, error, loading | DS, CH, ST, MD, SUM, FT, CD, BT, ES, ER, SK |
| 13 | Room details | `design/screens/{ar,en}/room-details-{light,dark}.png` | booked (in JS) | CD, ST, MD, BT, FT, SG, ES |
| 14 | Reviews | `design/screens/{ar,en}/reviews-{light,dark}.png` | empty, error, loading | AB, AV, CD, CH, ES, SK |
| 15 | Booking | `design/screens/{ar,en}/booking-{light,dark}.png` | availability-all, availability-one, loading, no-slots, price-changed | AB, CH, ST, MD, SUM, FT, BT, CD, ES, ER, SK |
| 16 | Checkout | `design/screens/{ar,en}/checkout-{light,dark}.png` | error, hold-expired, leave, loading, tax, voucher | AB, TF, PM, SUM, MD, FT, BT, CD, SH, TO, ES, ER, SK |
| 17 | Transfer sheet | `design/screens/{ar,en}/transfer-sheet-{light,dark}.png` | attached, invalid | SH, UB, MD, BT, CD, TO |
| 18 | Booking pending | `design/screens/{ar,en}/booking-pending-{light,dark}.png` | — | AB, ST, MD, CD, BT, FT, ES, ER |
| 19 | Booking rejected | `design/screens/{ar,en}/booking-rejected-{light,dark}.png` | — | AB, ST, MD, CD, BT, FT, ES, ER |
| 20 | Booking confirmed | `design/screens/{ar,en}/booking-confirmed-{light,dark}.png` | pending, upload-failed (in JS) | QR, CD, MD, BT, DL, TO |
| 21 | Active session | `design/screens/{ar,en}/active-session-{light,dark}.png` | error, extend, extras, loading, staff | AB, PR, MD, CD, SH, DL, BT, TO, ER |
| 22 | My bookings | `design/screens/{ar,en}/my-bookings-{light,dark}.png` | cancel, empty, error, loading | AB, BN, TB, ST, MD, CD, BT, DL, ES, ER, SK |
| 23 | Profile | `design/screens/{ar,en}/profile-{light,dark}.png` | error, loading, logout | BN, AV, TI, LR, CD, SHARE, ES, SK |
| 24 | Edit profile | `design/screens/{ar,en}/edit-profile-{light,dark}.png` | — | AB, AV, TF, BT, LR, TO, ER |
| 25 | Favorites | `design/screens/{ar,en}/favorites-{light,dark}.png` | empty, error, loading | AB, LC, ES, ER, SK |
| 26 | Redeem points | `design/screens/{ar,en}/redeem-points-{light,dark}.png` | loading, no-rewards, success | AB, TI, RO, CD, BT, DL, ES, ER, SK |
| 27 | Points history | `design/screens/{ar,en}/points-history-{light,dark}.png` | empty, error, loading | AB, CD, TI, BT, ES, ER, SK |
| 28 | My vouchers | `design/screens/{ar,en}/my-vouchers-{light,dark}.png` | empty, error, loading | AB, SG, TK, ST, MD, ES, ER, SK |
| 29 | Notifications | `design/screens/{ar,en}/notifications-{light,dark}.png` | empty, error, loading | AB, CD, AV, LR, BT, ES, ER, SK |
| 30 | Notification settings | `design/screens/{ar,en}/notification-settings-{light,dark}.png` | error, saving | AB, LR, BT, TO, ER |
| 31 | Terms | `design/screens/{ar,en}/terms-{light,dark}.png` | error, loading | AB, SG, DM, CD, ES, ER, SK |
| 32 | Help & support | `design/screens/{ar,en}/help-support-{light,dark}.png` | sent | AB, TF, LR, CD, BT, ES, ER |
| 33 | Tournaments | `design/screens/{ar,en}/tournaments-{light,dark}.png` | empty, error, filter, loading | AB, SR, CH, TC, MD, ES, ER, SK |
| 34 | Tournament details | `design/screens/{ar,en}/tournament-details-{light,dark}.png` | error, loading, payment, withdraw | AB, STT, MD, ST, BT, SH, SUM, ES, ER |
| 35 | Tournament match | `design/screens/{ar,en}/tournament-match-{light,dark}.png` | dispute, error, loading, submitted | AB, STT, CD, ST, BT, SH, ES, ER |
| 36 | Tournament history | `design/screens/{ar,en}/tournament-history-{light,dark}.png` | empty, error, loading | AB, STT, CD, ST, BT, ES, ER, SK |

## Notes

- `KazmoShareCard` is the 14th local component, found on Profile; it was missed by the first extraction and is corrected in `06-drift-and-decisions.md` and `missing-states.md`.
- `KazmoUploadBox` is a 3-screen component (Transfer sheet, Tournament payment, Tournament match) and is promoted to general in Block 1B.
- State families reuse the parent screen components; they are not a separate component set.
- No screen is missing an artboard: all 36 primary screens have AR/EN light/dark exports.
