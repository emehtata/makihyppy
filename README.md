# Makihyppy for Spectravideo

A small preservation and browser-port workspace for **Makihyppy**, a Finnish ski-jump game recovered from a Spectravideo SVI-328 cassette image.

## Contents

- `data/` contains preserved cassette images and archive metadata.
- `extract_svi_basic.py` extracts tokenized SVI/MSX BASIC from `.cas` images.
- `web/` is a dependency-free HTML5 Canvas browser port with practice and competition modes.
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
