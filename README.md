<div align="center">

# RF plasma toroid

**A ring of plasma in a glass flask, simulated in your browser.**

A real-time WebGL2 simulation of an RF plasma toroid: a ring of plasma induced in a 1 L flask by a 13.56 MHz work coil.
The ring tumbles, changes shape, pops out and re-strikes, and collapses into beaded filaments.
Knock copper powder into it and watch the colour and the emission spectrum change. The behaviour and colours are based on footage of real toroids.

![WebGL2](https://img.shields.io/badge/WebGL-2-990000?logo=webgl&logoColor=white)
![One file, no build](https://img.shields.io/badge/one%20file-no%20build-4cf0b0)
![Spectral colour](https://img.shields.io/badge/colour-real%20emission%20lines-7fa8ff)
![AWS](https://img.shields.io/badge/AWS-S3%20%C2%B7%20CloudFront-FF9900?logo=amazonwebservices&logoColor=white)

[**Live demo**](https://toroid.billbaran.us) · [Controls](#controls) · [Deploying](#deploying) · [Test hooks](#test-hooks)

<img src="docs/images/desktop.png" alt="The simulation on a desktop: a glowing white-blue plasma ring with a fainter ghost ring inside a glass flask on a work coil, with the control panel on the right showing RF power, gas pressure, the Xenon + Cu fill, and a live emission spectrum with lines labelled 428, 515, 578 and 658 nm" width="900">

</div>

The whole thing is one file, `site/index.html`, with no build step. Open it in any browser that supports WebGL2. It runs best with graphics acceleration turned on; the page warns you when the browser is drawing in software.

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

## Test hooks

`?warm=SECONDS&touch=1&fill=N&pres=P` runs the simulation ahead before the first frame (for headless screenshots). `?stats=SECONDS` simulates that long and logs ring, gap and filament durations to the console. `?prof=1` logs GPU time per render pass; `?scale=S` pins the render scale.
