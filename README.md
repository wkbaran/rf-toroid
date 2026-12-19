# RF plasma toroid

A real-time WebGL2 simulation of an RF plasma toroid: a ring of plasma induced in a 1 L glass flask by a 13.56 MHz work coil. The ring tumbles, changes shape, pops out and re-strikes, and collapses into beaded filaments. You can knock copper powder into it and watch the spectrum change.

The whole thing is one file, `site/index.html`, with no build step. Open it in any browser that supports WebGL2.

## Controls

- Drag to orbit the camera; scroll to zoom.
- Press and hold the glass to ground it: the ring locks in and settles.
- RF power and gas pressure sliders.
- Fill gas: Xenon, Xenon + Cu, Argon, Neon. Each colour comes from its emission lines.
- Low gas pressure with xenon brings out the emerald "aurora" along the glass and pearl-necklace filaments.
- **Knock flask** throws copper powder into the plasma (Cu lines at 407, 465, 515, 658 nm), and sparks ride the ring.
- The side panel shows the live emission spectrum.
- On phones and short windows the controls fold into a bar (tap **Controls** to open them), and the spectrum becomes a slim spectroscope strip. Brightness shows each line's strength. On tall screens the camera widens so the whole flask fits.

Line wavelengths are real; their relative strengths and the XeF band's shape are approximations.

## Deploying

Hosting is a private S3 bucket behind CloudFront, with an ACM certificate and a Route 53 alias (`infra/cloudformation.yaml`).

1. Copy `.env.example` to `.env`. Set `CUSTOM_DOMAIN` and `HOSTED_ZONE_ID` (the **public** zone).
2. With AWS CLI credentials configured, run one of these:

```sh
./scripts/deploy.sh          # or .\scripts\deploy.ps1   — stack + site
./scripts/deploy.sh --site   # or .\scripts\deploy.ps1 -Site — after editing the page
```

The first deploy waits for certificate validation and CloudFront, which takes about 5–15 minutes. A site-only deploy syncs `site/` and invalidates `/*`.

## Test hook

`?warm=SECONDS&touch=1&fill=N&pres=P` runs the simulation ahead before the first frame (for headless screenshots). `?stats=SECONDS` simulates that long and logs ring, gap and filament durations to the console. `?prof=1` logs GPU time per render pass; `?scale=S` pins the render scale.
