<div align="center">

# EduCAST: Personalized Educational Video Generation

**A Multi-Agent System for Personalized Educational Video Generation with Closed-Loop Review**

Qingyue Chen\*, Aarshdeep Singh Nandra\*, Huaiyuan Yao\*, Varun Shourie, Rayan Kazi, Hua Wei

<sub>\* Equal contribution</sub>

**AAAI-27 Demonstration Program**

[🌐 Project Website / GUI](https://darl-genai.github.io/EduCAST/) · [💻 Code](educast/)

</div>

https://github.com/user-attachments/assets/2458469f-d1ce-4295-8a68-eb0c531babb0

---

### Table of Contents

- [🌟 Overview](#-overview)
- [🚀 Quick Start](#-quick-start)
  - [1. Requirements](#1-requirements)
  - [2. Configure API Keys](#2-configure-api-keys)
  - [3. Run Agents](#3-run-agents)
  - [4. Project Organization](#4-project-organization)
- [🔍 Outputs and Review](#-outputs-and-review)
- [🙏 Acknowledgements](#-acknowledgements)
- [📌 Citation](#-citation)

---

## 🌟 Overview

EduCAST generates narrated educational media from a topic, learner profile, and learning goal. A planner builds the lesson, rendering agents create its scenes, and a visual reviewer checks the results and directs repairs before packaging.

**Key Features**

- 🎬 **Multiple renderers** — Manim animations, Remotion motion graphics, generated illustrations, and interactive exercises.
- 🤖 **Learner-conditioned planning** — scene content and explanations follow the requested audience and learning goal.
- 🔁 **Closed-loop review** — deterministic guards and a VLM reviewer inspect rendered scenes; failed scenes receive targeted repairs and another review.
- 🎧 **Playable lessons** — narration, captions, scene navigation, and interactive practice in one browser player.

<p align="center">
  <img src="docs/static/images/pipeline.png" alt="EduCAST pipeline" width="680">
</p>

---

## 🚀 Quick Start

### 1. Requirements

Install [Docker](https://docs.docker.com/get-docker/) with Compose. The image bundles Python 3.10 and the pinned packages, FFmpeg, Manim, LaTeX, Node.js with the Remotion template, and Chromium, so nothing else is needed on the host.

```bash
git clone https://github.com/DaRL-GenAI/EduCAST.git
cd EduCAST
docker compose build
```

On Linux, build with `HOST_UID=$(id -u) HOST_GID=$(id -g) docker compose build` so files written to `runs/` belong to your user. The build ends with a check that prints `ok` for each renderer.

### 2. Configure API Keys

```bash
cp .env.example .env
```

Set `OPENAI_API_KEY` in `.env`. Compose passes it to the container at run time; it is never copied into the image. The sample uses:

| Task | Default model |
| --- | --- |
| Planning and code generation | `gpt-5` |
| Visual review | `gpt-5` |
| Narration | `gpt-4o-mini-tts` |

The full pipeline additionally uses the image models listed in `.env.example` when image generation is enabled. Your API project must have access to the selected models.

### 3. Run Agents

#### (a) Bundled Sample — One Command

```bash
docker compose run --rm educast python -m educast --sample
```

This loads [sample_request.json](educast/assets/sample_request.json) and runs **planning → code generation → rendering and narration → visual review and repair → lesson packaging**.

The sample teaches **solving `x + 2 = 5`**, followed by an interactive question about `x + 1 = 4`. It enables narration, up to three reviews per scene, and up to two repairs after failed reviews. A scene that still fails review after its last repair is packaged anyway and listed in `bundle/warnings.json` (reviewer notes in `debug/*_HITL.txt`); set `"allow_unreviewed_bundle": false` to block packaging instead.

Output directory: `runs/sample_algebra/` on the host. Open the finished lesson with:

```bash
docker compose run --rm -p 127.0.0.1:8765:8765 educast \
  python -m educast.serve runs/sample_algebra/bundle --host 0.0.0.0
```

Then visit http://localhost:8765. For a separate run directory, add `--run-dir runs/algebra-new` to the sample command.

#### (b) Your Own Topic

Edit [request.json](request.json), then run:

```bash
docker compose run --rm educast python -m educast --request-json request.json --run-dir runs/lesson
```

Compose mounts `request.json` from the host, so edits apply without rebuilding the image.

Important request fields:

| Field | Purpose |
| --- | --- |
| `topic`, `audience`, `learning_goal` | What to teach and who to teach |
| `source_text` | Source material and lesson instructions |
| `enable_manim`, `enable_remotion`, `enable_image` | Available rendering agents |
| `enable_narration`, `voice` | Spoken narration |
| `max_review_rounds` | Maximum reviews per scene, with repairs between failed reviews |
| `allow_unreviewed_bundle` | `true` (default): package scenes that still fail review, with warnings; `false`: block packaging |

#### (c) Local GUI

```bash
docker compose up
```

Open http://localhost:8091, then enter your topic and API key. The local Studio, with job controls and logs, runs with `docker compose --profile studio up studio` at http://localhost:8080. More options are in [DOCKER.md](DOCKER.md).

<details>
<summary><b>Installing without Docker</b></summary>

Use **Python 3.10**, **Node.js 18+**, and FFmpeg. On Ubuntu/Debian:

```bash
sudo apt-get update
sudo apt-get install -y python3-venv python3-dev build-essential pkg-config \
  ffmpeg libcairo2-dev libpango1.0-dev fonts-liberation \
  texlive-latex-extra texlive-fonts-recommended dvisvgm
python3.10 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements/lock.txt
python -m playwright install --with-deps chromium
(cd educast/assets/remotion && npm ci)
```

Then run the same commands without the `docker compose run --rm educast` prefix, e.g. `python -m educast --sample` or `python -m gui.public`. See [SETUP.md](SETUP.md) for GUI deployment and tool overrides.

</details>

### 4. Project Organization

```text
EduCAST/
├── Dockerfile             # All-in-one runtime image (see DOCKER.md)
├── docker-compose.yml     # GUI, Studio, and one-off pipeline runs
├── requirements/          # Runtime dependencies and pinned Python environment
├── educast/
│   ├── assets/            # Sample request, fonts, templates, and Remotion project
│   ├── agents/            # Planner and rendering/narration agents
│   ├── reviewloop/        # Visual review, targeted repair, and retry loop
│   ├── pipeline.py        # End-to-end orchestration
│   ├── providers/         # API clients and usage accounting
│   └── bundle/            # Media, captions, and browser player
├── gui/                   # GUI server, frontend, and website builder
├── docs/                  # Published project website and demo
└── request.json           # Editable lesson request
```

Generated lessons and API records are saved under `runs/`, which is excluded from Git.

---

## 🔍 Outputs and Review

Run artifacts (the bundle and final summary appear only after successful packaging):

| Path within the run directory | Contents |
| --- | --- |
| `blueprint/lesson_blueprint.json` | Generated lesson plan |
| `media/` | Rendered scene videos |
| `work/<scene>/narration.mp3` | Generated narration |
| `rendered_scenes.json` | Scene results and review status |
| `debug/` | Reviewer feedback and repair records |
| `bundle/index.html` | Finished lesson player |
| `result.json`, `usage.json` | Run summary and API usage |

To resume review/repair, then package the approved scenes, use the same request and run directory:

```bash
python -m educast --sample --run-dir runs/sample_algebra --stage 2
python -m educast --sample --run-dir runs/sample_algebra --stage 3
```

Pinned dependencies and saved requests make the workflow repeatable. Generated content and review scores can vary across API calls; scenes that fail review are packaged with their failures listed in `bundle/warnings.json`, never silently.

---

## 🙏 Acknowledgements

EduCAST builds on [Manim Community](https://www.manim.community/), [Remotion](https://www.remotion.dev/), and [Playwright](https://playwright.dev/python/). See also our [Instructional Agents](https://darl-genai.github.io/instructional_agents_homepage/) project.

## 📌 Citation

```bibtex
@inproceedings{chen2027educast,
  title     = {EduCAST: A Multi-Agent System for Personalized Educational Video Generation with Closed-Loop Review},
  author    = {Chen, Qingyue and Nandra, Aarshdeep Singh and Yao, Huaiyuan and Shourie, Varun and Kazi, Rayan and Wei, Hua},
  booktitle = {Proceedings of the AAAI Conference on Artificial Intelligence (Demonstration Track)},
  year      = {2027}
}
```
