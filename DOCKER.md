# Running EduCAST with Docker

The image bundles Python 3.10 with the pinned `requirements/lock.txt`, FFmpeg,
Cairo/Pango, LaTeX + `dvisvgm`, Node.js 20 with the Remotion template's
`node_modules`, and Playwright Chromium. You only need Docker on the host.

## Build

```bash
docker compose build
# or: docker build -t educast .
```

The build ends with a self-check that prints `ok` for ffmpeg, manim,
latex+dvisvgm, remotion and chromium. On Linux, the `HOST_UID`/`HOST_GID` variables make the
container user match yours so files in `./runs` stay editable:

```bash
HOST_UID=$(id -u) HOST_GID=$(id -g) docker compose build
```

## API key

Copy `.env.example` to `.env` and set `OPENAI_API_KEY`. Compose passes it into
the container at run time; `.dockerignore` keeps every `.env*` file out of the image.

## Run

| Task | Command | Open |
| --- | --- | --- |
| Public lesson composer | `docker compose up` | http://localhost:8091 |
| Local Studio (job controls, logs) | `docker compose --profile studio up studio` | http://localhost:8080 |
| Bundled sample | `docker compose run --rm educast python -m educast --sample` | — |
| Your own request | `docker compose run --rm educast python -m educast --request-json request.json --run-dir runs/lesson` | — |
| Play a finished lesson | `docker compose run --rm -p 127.0.0.1:8765:8765 educast python -m educast.serve runs/lesson/bundle --host 0.0.0.0` | http://localhost:8765 |

Generated lessons are written to `./runs` on the host, and `request.json` is
mounted from the host, so edits apply without a rebuild. For another request
file, mount it too, e.g. `-v "$PWD/my_request.json:/app/my_request.json:ro"`.

Ports are bound to `127.0.0.1` only. Put the server behind HTTPS and access
control before exposing it, since requests carry API keys.

## Without Compose

```bash
docker run --rm -it --env-file .env -v "$PWD/runs:/app/runs" --shm-size=1g \
  educast python -m educast --sample
docker run --rm -it -p 127.0.0.1:8091:8091 -v "$PWD/runs:/app/runs" --shm-size=1g educast
```
