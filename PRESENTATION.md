# RoutePulse / The Food Runner — Presentation Deck (12–15 slides · 10–15 min)

Use this as copy-paste content for **Google Slides** or **PowerPoint**. Aim for **~1 minute per slide**; speaker notes suggest pacing.

**Presenters:** both members should take alternating slides (see Slide 12). Everyone must be ready to explain **code + Firebase** choices (rubric).

---

## Slide 1 — Title

**On slide**
- **RoutePulse** — *The Food Runner*
- Mobile App Development · Final project
- **Team:** Govardhana Lakshmi Abhinaya Mandela · Sattwik Bhattacharjee
- Stack: **Flutter · Firebase** (Auth, Firestore, Storage, FCM)

**Speaker notes**
- 20 seconds: name the course deliverable and stack; point to running APK / emulator.

---

## Slide 2 — Problem & who it’s for

**On slide**
- **Problem:** fragmented communication between **customer · restaurant · driver**; weak dispatch; poor visibility into order state.
- **Users:** hungry customers, kitchen operators, gig drivers.
- **Outcome we want:** one synchronized flow with **transparent status** and **fair, explainable** driver matching.

**Speaker notes**
- Tie to real pain (late food, “where’s my driver?”). Don’t read the slide verbatim.

---

## Slide 3 — Objectives (what success means)

**On slide**
- **Objectives**
  1. Role-based accounts (**customer / restaurant / driver**).
  2. **Real-time** order lifecycle in **Firestore**.
  3. **Assignment module:** score drivers → offer → accept → deliver.
  4. **Visibility:** live tracking + stored ranking rationale.
  5. **Firebase product requirement:** Auth + Firestore + **Storage** + **FCM**.

**Speaker notes**
- Map each bullet to a demo moment you will show live.

---

## Slide 4 — Inputs & outputs (core “module”)

**On slide**
- **Inputs to assignment engine**
  - Driver **GPS** + **status** (available / near done / busy)
  - Restaurant **coordinates**
  - Order **urgency** (0–1 from checkout)
- **Outputs**
  - Ranked **candidate list** + **weights** persisted on the order
  - **Top driver offer** (`offeredDriverId`) + expiry
  - UI updates via **Firestore listeners**

**Speaker notes**
- This slide answers “what goes in, what comes out” for graders who use I/O language.

---

## Slide 5 — High-level solution (one picture)

**On slide** — paste this **Mermaid** into [mermaid.live](https://mermaid.live) → export PNG → put on slide.

```mermaid
flowchart LR
  subgraph client[Flutter app]
    C[Customer]
    R[Restaurant]
    D[Driver]
  end
  subgraph fb[Firebase]
    A[Auth]
    FS[(Firestore)]
    ST[Storage]
    MS[FCM]
  end
  C --> FS
  R --> FS
  D --> FS
  C --> A
  R --> A
  D --> A
  R --> ST
  D --> ST
  D --> MS
```

**Speaker notes**
- “Thin client, Firebase is the system of record; Flutter listens and renders.”

---

## Slide 6 — Key UI flow (role journey)

**On slide** (linear flow — wireframe-style labels)

```
Customer: Discover → Menu → Checkout → Track
Restaurant: Kitchen → Confirm → Dispatch
Driver: Offers → Accept → Delivering → Proof / Complete
```

- **Empty states** until the pipeline runs (intentional — multi-role demo).

**Speaker notes**
- Walk left-to-right; mention **Help (?)** in app for the same flow during solo testing.

---

## Slide 7 — Data model (Firestore)

**On slide** — bullet schema (enough for UML-style coverage)

| Collection | Purpose |
|------------|---------|
| `users` | profile, **role**, driver **GPS** / **status**, FCM token |
| `restaurants` | listing, **lat/lng**, owner |
| `menu_items` | belongs to restaurant |
| `orders` | lines, **urgency**, **status**, **assignmentCandidates**, **offeredDriverId**, driver |
| `reviews` | optional post-delivery (API present) |

**Speaker notes**
- Say why **drivers are `users`** with `role: driver` (not a separate `drivers` collection) — simpler security + queries.

---

## Slide 8 — Architecture decisions (why this shape)

**On slide**
- **Flutter + Provider:** app-wide services + **CartController** above `Navigator` so pushed routes (menu/checkout) share state.
- **Repositories** per domain (`OrderRepository`, `UserRepository`, …) — testable assignment **engine** stays pure Dart.
- **Graduate:** **geohash prefilter** before scoring; **transaction** on accept; **map** reads live driver + restaurant coords.

**Speaker notes**
- Trade-off in one line: “Client-side dispatch on **Dispatch** tap — real-time is **document streams**, not continuous background re-ranking.”

---

## Slide 9 — Assignment logic (pseudocode)

**On slide**

```
FOR each driver with GPS in (geohash pool OR full pool):
  distanceScore = 1 / (1 + km_to_restaurant)
  urgencyScore = clamp(order.urgency, 0, 1)
  statusScore = f(available > near_done > busy)
  total = (wD*distance + wU*urgency + wS*status) / (wD+wU+wS)
SORT by total DESC
IF no non-busy drivers: rerun including busy (fallback)
WRITE candidates[] + offer top driver to Firestore
```

Weights on slide: **0.45 / 0.35 / 0.20** (distance / urgency / status).

**Speaker notes**
- Point to `assignment_engine.dart` on disk; mention **explainability**: each row has `components` JSON for the rubric.

---

## Slide 10 — Firebase integration (evidence)

**On slide**
- **Auth:** email/password; role in `users/{uid}`.
- **Firestore:** `.snapshots()` streams for orders + offers + tracking.
- **Storage:** menu images + delivery proof (with graceful fallback if bucket unavailable).
- **FCM:** token saved on sign-in; foreground/background handlers registered in `main.dart`.

**Speaker notes**
- Show **Firebase Console** screenshot in appendix if allowed; live demo proves writes.

---

## Slide 11 — Testing & validation

**On slide**
- **Strategy:** unit tests for **pure assignment** logic; widget smoke; manual E2E across three roles.
- **Sample tests:** closer driver ranks higher; **busy-only pool** triggers fallback wave (`test/assignment_engine_test.dart`).
- **Bugs / fixes tracked informally:** e.g. **CartController** not found on pushed routes → lifted provider above `MaterialApp`; driver **Busy** vs **Available** confusion → UI warning + copy; **Dispatch** ordering clarified for demos.

**Speaker notes**
- Run `flutter test` live or show terminal screenshot in appendix.

---

## Slide 12 — Team & contributions

**On slide** (align with signed proposal)

| Member | Focus in this repo |
|--------|---------------------|
| **Govardhana Lakshmi Abhinaya Mandela** | Customer UX (Discover, orders, checkout, tracking), UI theme & polish, documentation / presentation |
| **Sattwik Bhattacharjee** | Firebase wiring, assignment engine & dispatch, driver/restaurant flows, tests, Storage/FCM integration |

**Speaker notes**
- **Each person** should take **4–5 slides** in delivery and answer **one** curated “why did you…” question with **file + line** reference.

---

## Slide 13 — Live demo checklist (60–90 s)

**On slide**
1. Restaurant → menu → **Confirm** → **Dispatch**
2. Driver → **Available** → **Save location** → **Accept** → **Delivering** → complete (+ proof if Storage on)
3. Customer → **Track** → expand **Assignment scores**

**Speaker notes**
- Rehearse once with **three accounts**; keep Firebase project stable.

---

## Slide 14 — Code evidence (snippets for slide)

**On slide** — keep **short**; full file paths in footer.

**A — Weighted total (concept)**  
`lib/services/assignment_engine.dart` — loop builds `DriverScore` with `distanceComponent`, `urgencyComponent`, `statusComponent`, then sorts.

**B — Persist explainability + offer**  
`lib/services/order_repository.dart` — `dispatchAssignment` writes `assignmentCandidates`, `weightsUsed`, `offeredDriverId`.

**C — Real-time UI**  
`lib/services/order_repository.dart` — `watchOffersForDriver` / `watchOrder` use `.snapshots()`.

**Speaker notes**
- Do not paste more than **15 lines** per snippet on the slide; bring IDE for deep dive if asked.

---

## Slide 15 — Summary & Q&A

**On slide**
- **Delivered:** synchronized **three-role** delivery + **weighted, explainable** assignment + **live** Firestore + **Storage/FCM**.
- **Graduate:** geohash prefilter · transactional accept · map tracking.
- **Questions**

**Speaker notes**
- Thank the instructor; both step forward for Q&A.

---

### Timing cheat sheet (12 slides option)

If you must hit **12 slides**, merge **4+5** (solution diagram + architecture), **6+7** (UI + schema short), **13+15** (demo + close).

### Optional appendix (not counted in 15)

- Firestore security rules file names
- `flutter test` screenshot
- One sequence diagram: `placed → confirmed → driver_offered → assigned → delivered`

---

### Presenter participation (rubric reminder)

- Split slides **before** rehearsal; each member leads **demo segment** they own (customer path vs Firebase/assignment path).
- Prepare **two** “defense” answers each with **code path** + **trade-off** (e.g. client dispatch vs Cloud Functions).
