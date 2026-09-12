# VoxCM2 self host with GPU

1. Clone this repository and start docker container

```bash

docker compose up -d

```

2. Login tunnel
```bash

clf.cmd cloudflared --help

```
3. Setup tunnel

```bash

clf.cmd cloudflared --help

# Example (use voxcpm2 service name in docker-compose.yml)
clf.cmd tunnel gradio gradio-voxcmp.appkh.online http://gradio:7860
clf.cmd tunnel voxcpm2 gradio-voxcpm2.appkh.online http://voxcpm2:7860

clf.cmd cloudflared tunnel route dns delete gradio-voxcmp2.appkh.online

```