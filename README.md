# Mossland City Life Sim (archived prototypes)

<!-- opendevs-badges:start -->
![Status: Archive](https://img.shields.io/badge/Status-Archive-64748b?style=flat)
[![License (code): MIT](https://img.shields.io/badge/License%20%28code%29-MIT-64748b?style=flat)](https://github.com/MosslandOpenDevs/mossland-city-life-sim/blob/main/LICENSE)
<!-- opendevs-badges:end -->

Two shelved attempts at turning [Mossland City](https://city.moss.land) into a game. Built 15–22 December 2026, then dropped. This repository keeps the code and a short record of what was built and why it was shelved.

[한국어](README.ko.md) · [Notices](NOTICE.md) · [MIT License](LICENSE)

**Status: Archive.** Not maintained. Not an official Mossland service.
All money and assets in the game are fictional. Nothing here is investment advice. Company-like names inside the game are made-up parodies.

## What was built

Both attempts were shelved.

**1. First build: `first-build/`**
A life sim and visual novel. You move to the city with no money, take part-time jobs, eat and sleep. It covers the opening up to the first weekly settlement. It has art, a script, a city map and an in-game phone, and reads weather and news from Mossland City's public state. Investing, shops and buying a home were planned but not built.

**2. Rewrite: `rewrite/`**
The design was rewritten from scratch and rebuilt. You pick one of eight characters and live from age 20 to 80 across seven chapters: first home, first job, housing and banking and a car, investing, your own shop, relationships and holidays, retirement. It uses no image files, only text and shapes drawn in code. `rewrite/design/` also holds a plan to shorten one life to 360 days. The code is the earlier 1,800-day version.

## Screenshots

| First build | | |
|---|---|---|
| ![first build 1](docs/first-1.png) | ![first build 2](docs/first-2.png) | ![first build 3](docs/first-3.png) |

*Note: First build screenshots include AI-generated images (GPT image). See [NOTICE.md](NOTICE.md).*

| Rewrite | | |
|---|---|---|
| ![rewrite 1](docs/rewrite-1.png) | ![rewrite 2](docs/rewrite-2.png) | ![rewrite 3](docs/rewrite-3.png) |

## Why it was shelved

- **It was boring.** Most of the play was managing meters: meals, sleep, stamina, money.
- **Fixes made it more complicated.** Each time the fun fell short, a system was added or changed. What grew was the rule set.
- **It was too helpful.** Hints and recommendations kept adding buttons, and left the player less to decide.
- **It drifted from the starting point.** It began with Mossland City and ended up as a game that had little to do with that city.
- **It was played too late.** The design documents were finished and the game built to the end before anyone really played it.

An automated comparison of play strategies pointed the same way: doing a bit of everything was the best strategy for all eight characters, and nothing new happened after day 400 (`rewrite/notes/fun-check.md`).

## What we learned

- You cannot tell whether a game is fun from a design document. You have to play it.
- Build small and play right away.
- When it is not fun, remove before you add.

The project continues as a mock-investing game set in Mossland City.

## Run locally

Built with Godot **4.7.2**. Open the two projects separately.

- Rewrite: open `rewrite/game/project.godot` and press F5. Then [새 인생 시작] → a character card → [○○로 시작].
- First build: open `first-build/game/project.godot` and press F5. Tap the title to start.

On first open, Godot re-imports the images and fonts. With this repository, both projects were checked to open without errors and show their first screen, and the included automated tests (rules and screen flow) pass.

- The rewrite was laid out for a tall phone screen. In the default window (450×800) text on the character cards overflows and some buttons are cut off.
- The first build tries to read Mossland City's public state when it runs.

## Layout

```
├─ rewrite/          Rewrite
│  ├─ game/          Godot project (rules core, screens ui, numbers data, tests)
│  ├─ design/        Design documents, decision log, screen plan
│  └─ notes/         Development notes, UI reviews, playtests, fun check
├─ first-build/      First build
│  ├─ game/          Godot project (art and sound effects included)
│  ├─ design/        Script, art research
│  └─ art-prompts/   Prompts and scripts used to generate the art
└─ docs/             Screenshots, list of renamed files
```

Documents and comments are written in Korean.

## Limits

- This is a record, not a finished game. Balance numbers are trial values.
- Some documents point to files that are not in this repository (test screenshots, older design documents, production notes, some research notes). They were left out on publication or removed during development.
- The original full-size art (about 221 MB) is left out. The reduced images the game uses are all included.
- Seven short video clips made with a video generator were never used in the game and are left out. Only their prompts remain.

## Assets and notices

See [NOTICE.md](NOTICE.md) for where the images, sound effects, fonts and recorded city data come from.

## License

[MIT](LICENSE). The Pretendard font keeps its own license (SIL OFL 1.1), see [NOTICE.md](NOTICE.md).

---

Authoring: **AI-assisted · human review pending before publication** · [AI-Generated Content Labelling Policy v1.0](https://github.com/mossland/Disclosure-and-Materials/blob/main/disclosures/2026/2026-09-16_ai-content-labelling-policy.md)
