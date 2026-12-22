# Makihyppy for Spectravideo

A small preservation and browser-port workspace for **Makihyppy**, a Finnish ski-jump game recovered from a Spectravideo SVI-328 cassette image.

## Contents

- `data/` contains preserved cassette images and archive metadata.
- `extract_svi_basic.py` extracts tokenized SVI/MSX BASIC from `.cas` images.
- `web/` is a dependency-free HTML5 Canvas browser port with practice and competition modes.
- `zen/` is a touchscreen port for the Creative ZEN X-Fi2.
- `k8s/` contains a Kubernetes Deployment and `LoadBalancer` Service.

## Extract BASIC

```sh
python3 extract_svi_basic.py data/makihyppy.cas data/makihyppy.bas
```

## Run locally

Open `web/index.html` directly in a browser, or start a local server. The
`run` target creates `.venv` on first use:

```sh
make run
```

Then open `http://localhost:8877`.

The browser game controls are:

- `Space`: begin the approach and take off near the end of the ramp.
- `A` / `D`: adjust ski angle during flight.

## Creative ZEN X-Fi2

The Zen port has practice and a simplified competition against computer
jumpers. Tap **Jump** to start and take off, then **Raise** or **Lower** to
adjust stance; land in stance 1 or 2. Press the player's Home button to exit.
Hold Raise or Lower to keep changing stance, and press Jump at the ramp edge.
The clean runout also uses Raise and Lower, and holding Jump lifts the skier.
Competition uses one human player, configurable AI opponents and rounds; name
entry and persistent hall-of-fame records are not included.
The simulation follows the browser's animation phases, but runs once per render
loop: the player's frame timing and touch behavior still need hardware calibration.

With Python 3 and a little-endian 64-bit Lua 5.1 compiler (`luac5.1`), run
`python3 zen/build.py` and copy `zen/dist/Makihyppy` into the player's
`Applications` directory. Set `LUAC51` if the compiler is not on `PATH`.
The port uses APIs inferred from the player's bundled applications.
Run its game and simulated-device tests with `python3 zen/run_tests.py`
(requires `lua5.1`; set `LUA51` if necessary). If Node.js is available, this
also compares game-state traces against the browser implementation.

## Theoretical maximum jump distance

The hill (`M`) and flight (`P`) tables are fixed data taken directly from the
BASIC `DATA` statements, so the maximum possible distance is fully
determined. Simulating the exact touchdown physics from `computeDistance()`
(line 460) gives a hard ceiling of **126.0 m**, reached with:

- A perfect takeoff, `H = 65` (dead center of the `62 < H < 68` window), so
  no timing penalty is added to `K`.
- Holding stance 3 (the only stance with zero per-frame `K` cost) for the
  entire flight.
- Switching to stance 2 on the very last frame that would otherwise trigger
  a stance-3 crash, turning what would be a fall into a clean landing
  without shortening the flight.

Letting the same flight end in a crash instead (same airborne time, but with
the `-15` penalty from line 450) tops out at 108.5 m, and no reachable
two-stage stance switch (landing in stance 1) beats 126.0 m either.

## Tests

Run the standard-library unit tests with:

```sh
make test
```

Install the dev dependency and enforce the 90% coverage threshold with:

```sh
python3 -m pip install --user -r requirements-dev.txt
make coverage
```

Run the browser tests with Playwright:

```sh
npm install
npx playwright install chromium
make e2e
```

## Container image

The container serves the game on port `8877`.

```sh
make build
make start
make status
make logs
make stop
make remove
```

The default image is the local `makihyppy:latest` tag. Set `IMAGE` to your
private registry image when building or pushing:

```sh
make build IMAGE=registry.example.com/makihyppy:latest
make push IMAGE=registry.example.com/makihyppy:latest
```

`build_web_version.py` writes `web/version.js` during the image build. The displayed version remains stable until the browser source changes.

## Kubernetes

The manifests expect the `makihyppy` namespace. Before applying them, replace
`registry.example.com/makihyppy:latest` in `k8s/deployment.yaml` with your image:

```sh
kubectl create namespace makihyppy
kubectl apply -f k8s/
kubectl get service -n makihyppy makihyppy
```

The Service is type `LoadBalancer` on port `8877`, ready to be reached by an external reverse proxy or a load-balancer implementation provided by the cluster.

## License and Attribution

The Python extractor, browser port, container configuration, and Kubernetes manifests are licensed under the [MIT License](LICENSE).

The cassette images in `data/` are preserved source artifacts and are not relicensed by this repository. Makihyppy was developed by Anssi Pulkkinen and published in Mikrobitti issue 1/1985. The extracted BASIC listing retains its original author credit.
