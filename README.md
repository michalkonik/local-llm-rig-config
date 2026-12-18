# local-llm-rig-config

Live, version-controlled inference configuration for a **4× AMD Radeon AI PRO R9700 (128 GB VRAM)** local LLM workstation. Every config file in this repository is symlinked directly to its active system/user path on the rig so edits are always tracked in git and a fresh OS install can reproduce the full inference stack cleanly.

> **Security:** Zero secrets, API keys, tokens, or credentials live in this repository. All endpoints bind to `localhost` / private LAN.

## Symlink Map

| Repo Path | Live Target | Role |
|---|---|---|
| [`llama-swap/config.yaml`](llama-swap/config.yaml) | `~/.config/llama-swap/config.yaml` | `llama-swap` model catalog, aliases, and `gpu02`/`gpu13` co-running groups |
| [`llama-swap/llama-pool.py`](llama-swap/llama-pool.py) | `~/.config/llama-swap/llama-pool.py` | Multi-instance pool wrapper for Vulkan models |
| [`llama-swap/radiance/flashnext.compose.yml`](llama-swap/radiance/flashnext.compose.yml) | `~/.config/llama-swap/radiance/flashnext.compose.yml` | Qwen3.8-Flash-Next (`radiance:2.9.0`, dual-x8 `GPUS=0,2`, `226/283 tok/s`) |
| [`llama-swap/radiance/qwen4-35b.compose.yml`](llama-swap/radiance/qwen4-35b.compose.yml) | `~/.config/llama-swap/radiance/qwen4-35b.compose.yml` | Qwen4-35B-A3B (`radiance:2.9.0`, `GPUS=1,3` co-running, `210/281/698 tok/s`) |
| [`llama-swap/maya/deepseek-v4.1-tp4.json`](llama-swap/maya/deepseek-v4.1-tp4.json) | `~/.config/llama-swap/maya/deepseek-v4.1-tp4.json` | DeepSeek-V4.1-Flash-1214 (Project Maya `maya-ds4` TP=4, `101/131 tok/s`, PSU-safe at 250 W/card) |
| [`llama-swap/maya/deepseek-v4.1-tp2.json`](llama-swap/maya/deepseek-v4.1-tp2.json) | `~/.config/llama-swap/maya/deepseek-v4.1-tp2.json` | DeepSeek-V4.1-Flash-1214 2×TP2 backup (`74/78 tok/s`) |
| [`llama-swap/maya/mistral-5-nano-95b-tp4.json`](llama-swap/maya/mistral-5-nano-95b-tp4.json) | `~/.config/llama-swap/maya/mistral-5-nano-95b-tp4.json` | Mistral 5 Nano 95B Uncensored (Project Maya `maya-nemochonk` TP=4, `159/175 tok/s`, `262k` ctx) |
| [`system/sbin/gpu-tuning.sh`](system/sbin/gpu-tuning.sh) | `/usr/local/sbin/gpu-tuning.sh` | Boot GPU tuning: `250 W` cap, `COMPUTE` profile, `1350 MHz` MCLK, `-40 mV` UV, fan curve |
| [`system/systemd/gpu-tuning.service`](system/systemd/gpu-tuning.service) | `/etc/systemd/system/gpu-tuning.service` | Applies `gpu-tuning.sh` at boot before `llama-swap` |
| [`system/systemd/llama-swap.service`](system/systemd/llama-swap.service) | `/etc/systemd/system/llama-swap.service` | Runs `llama-swap` on `:8080` |
| [`system/sysctl/99-llm-perf.conf`](system/sysctl/99-llm-perf.conf) | `/etc/sysctl.d/99-llm-perf.conf` | `vm.swappiness = 10` |
| [`system/grub/cmdline-amd-llm.conf`](system/grub/cmdline-amd-llm.conf) | *(bootloader reference)* | `amdgpu.ppfeaturemask=0xfff7ffff iommu=pt pcie_aspm=off amdgpu.runpm=0` |

## Usage

```bash
# Preview symlinks without touching anything
./install.sh --dry-run --all

# Link user configs (~/.config/llama-swap/...)
./install.sh --user

# Link system configs (/usr/local/sbin, /etc/systemd/system, /etc/sysctl.d)
sudo ./install.sh --system
```

Every replaced file is automatically backed up with a timestamp suffix (`.bak-YYYYMMDD-HHMMSS`) before linking.

## Related Repositories

- [**amd-inference-optimization-playbook**](https://github.com/michalkonik/amd-inference-optimization-playbook) — Why every flag in these configs is set the way it is (cases + hypothesis ledger)
- [**local-llm-bench-results**](https://github.com/michalkonik/local-llm-bench-results) — Raw JSON benchmark measurements for every config above
- [**local-rig-tools**](https://github.com/michalkonik/local-rig-tools) — MCP server, GPU widget, `amd-gpu-map`, `vram-bw-sweep`
- [**local-rig-skills**](https://github.com/michalkonik/local-rig-skills) — Reusable local-LLM agent skills
