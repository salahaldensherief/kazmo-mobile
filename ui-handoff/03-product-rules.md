# Product rules that touch the UI

These are copied from the existing product/business documents, not invented here.

- **No maximum session duration.** The only limit is another booking in the following hours.
- **Open time (`وقت مفتوح`) is charged at a higher hourly rate than the fixed durations.**
  The exact rate is still open; see `08-open-questions.md`.
- **A duration that cannot be booked is shown disabled, with the reason.** It is never hidden.
- **There is no tax today.** The tax row renders only when tax is greater than zero.
- **A discount applies to the whole session, including extensions, and both figures are always shown.**
- **Buttons are 48 height and 12 radius.** No shadow language exists.
- **All user-facing Arabic copy is Modern Standard Arabic (فصحى)** across every screen, dialog,
  error state, empty state, toast, and notification — never Egyptian colloquial. Error copy
  follows clean MSA phrasing (e.g., **تعذّر تحميل X** / **تعذّر إتمام X**).
- **A root screen has no back control.**
