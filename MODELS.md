# Live Model Lineup & Decision Guide (`llama-swap :8080`)

This document is the single source of truth for **all 7 active models** served by `llama-swap` on the **4× AMD Radeon AI PRO R9700 (128 GB VRAM)** rig. Every speed number below is measured client-side via [`bench_stream.py`](https://github.com/michalkonik/local-llm-perf-bench) using **vendor sampling** (no greedy-decoding inflation) under the live `gpu-tuning.service` profile (`250 W/card`, `COMPUTE`, `1350 MHz MCLK`, `-40 mV UV`).

---

## Quick Decision Matrix — Which Model Should I Pick?

| What you are doing | Pick this `llama-swap` entry | Model ID / Alias | Why |
|---|---|---|---|
| **Hardest reasoning, architecture, security analysis, complex debugging** | **`#1 DeepSeek-V4.1-Flash-1214 Uncensored`** | `deepseek` / `ds41` | Smartest model on the rig (748B MoE), 97.5–123.4 tok/s, 256k ctx |
| **High intelligence + faster heavy tasks (18 s load)** | **`#2 Mistral 5 Nano 95B Uncensored`** | `mistral` / `nemochonk` | Tier 2 intelligence, 262k ctx, 143–175 tok/s, loads in 18 s |
| **Daily driver (99% of chats, coding, Open WebUI, Hermes, OpenClaw + images)** | **`#3 Qwen3.8-Flash-Next Uncensored`** | `qwen3.8` / `uncensored` | Best balance of speed (199–283 tok/s), intelligence, vision, and 200k ctx; stays resident on GPUs `0+2` |
| **3–4 heavy parallel Qwen3.8 agents at once** | **`#3` + `#3b Qwen3.8-Flash-Next #2`** | `qwen3.8` + `qwen3.8-2` | Runs a 2nd copy on GPUs `1+3` alongside `#3` (4 × 200k slots total) |
| **Fast helper / sub-agents running alongside `#3 Qwen3.8` (up to 8 slots + images)** | **`#4 Qwen4-35B-A3B Uncensored`** | `qwen4` / `qwen3.6` | Co-runs on GPUs `1+3` without unloading `#3`; 238–335 tok/s x1, 743 tok/s x4, 262k ctx |
| **Large autonomous agent swarm (8–16 parallel agents)** | **`#4b Qwen4-35B-A3B Uncensored x4`** | `qwen4-x4` / `qwen4-pool` | 4-GPU TP=4 pool, 16 × 262k slots, 283–389 tok/s x1, **1,071 chat / 3,146 code tok/s at x8** |
| **Natural Polish prose, letters, emails, Polish-first drafting** | **`#5 Bielik 11B - Polish`** | `bielik` | Dedicated Polish specialist on 1 GPU, starts in seconds |

---

## Complete Serving Hierarchy (Smartest → Simplest)

| Rank | `llama-swap` Display Name | Model ID | Key Aliases | Engine & Quant | GPUs | Context × Slots | Cold Start | Chat `x1` (tok/s) | Code 16k `x1` (tok/s) | Multi-Stream | Vision | Co-Runs With |
|---:|---|---|---|---|---|---:|---:|---:|---:|---|---:|---|
| **#1** | `#1 DeepSeek-V4.1-Flash-1214 Uncensored - 4 GPU (Maya TP4)` | `deepseek-v4.1-flash-tp4` | `deepseek`, `ds41`, `deepseek-v4.1`, `deepseek-v4.1-flash-uncensored` | Project Maya `maya-ds4` (IQ1_M + DSpark, TP=4) | `0,2,1,3` (4 GPU) | `256k` × 1 | ~45 s | **97.5** | **123.4** | — | No | Exclusive (unloads all) |
| **#2** | `#2 Mistral 5 Nano 95B Uncensored - 4 GPU (Maya TP4)` | `mistral-5-nano-95b-uncensored` | `mistral`, `mistral-5`, `nemochonk` | Project Maya `maya-nemochonk` (Heretic MXFP4 + MTP, TP=4) | `0,2,1,3` (4 GPU) | `262k` × 1 | ~18 s | **143–160** | **158–175** *(206 peak)* | — | No | Exclusive (unloads all) |
| **#3** | `#3 Qwen3.8-Flash-Next Uncensored - flagship (radiance, 2 GPU)` | `qwen3.8-flash-next-uncensored` | `qwen3.8`, `uncensored`, `smartest` | Radiance `2.9.0` (IQR-V4, adaptive+hybrid draft, `NGRAM=ram`) | `0,2` (2× x8) | `200k` × 2 | ~26 s | **199–226** | **242–283** | `379–393` (x2) | **Yes** | **`#3b` or `#4`** (`gpu13`) |
| **#3b** | `#3b Qwen3.8-Flash-Next Uncensored #2 - parallel (radiance, 2 GPU)` | `qwen3.8-flash-next-uncensored-2` | `qwen3.8-2`, `uncensored-2` | Radiance `2.9.0` (IQR-V4, `NGRAM=disk`) | `1,3` (2× x4) | `200k` × 2 | ~26 s | **145–175** | **~200** | `~294–595` (with `#3`) | **Yes** | **`#3`** (`gpu02`) |
| **#4** | `#4 Qwen4-35B-A3B Uncensored - fast agent (radiance, 2 GPU)` | `qwen4-35b-a3b-uncensored` | `qwen4`, `qwen4-35b`, `qwen3.6` *(compat)* | Radiance `2.9.0` (IQ8R-V4 + DFlash2 + cvec, `NSPEC=3`) | `1,3` (2× x4) | `262k` × 8 | ~20 s | **238–249** | **327–335** | **581 chat / 743 code** (x4) | **Yes** | **`#3`** (`gpu02`) |
| **#4b** | `#4b Qwen4-35B-A3B Uncensored x4 - many agents (radiance, 4 GPU)` | `qwen4-35b-a3b-x4` | `qwen4-x4`, `qwen4-pool`, `qwen3.6-x4` *(compat)* | Radiance `2.9.0` (IQ8R-V4 + DFlash2 + cvec, TP=4, `NSPEC=3`) | `0,2,1,3` (4 GPU) | `262k` × 16 | ~25 s | **283–310** | **369–389** | **1,071 chat / 3,146 code** (x8) | **Yes** | Exclusive (unloads all) |
| **#5** | `#5 Bielik 11B - Polish (llama.cpp Vulkan, 1 GPU)` | `bielik-11b` | `bielik` | `llama.cpp` Vulkan (`Q8_0`, custom Hermes-3 tool template) | `0` (1 GPU) | `32k` × 1 | ~4 s | **~48** *(37 @ 14k)* | — | — | No | Exclusive (unloads all) |

---

## GPU Groups & Co-Running Topology

`llama-swap` splits the 4× R9700 cards into two non-overlapping 2-GPU pairs (`gpu02` and `gpu13`) so your daily driver stays hot while helper agents run alongside it:

```text
┌─────────────────────────────────────┐   ┌─────────────────────────────────────┐
│ Group: gpu02 (PCIe Gen5 x8 + x8)    │   │ Group: gpu13 (PCIe Gen5 x4 + x4)    │
│ GPU 0 (03:00.0) + GPU 2 (09:00.0)   │   │ GPU 1 (06:00.0) + GPU 3 (19:00.0)   │
├─────────────────────────────────────┤   ├─────────────────────────────────────┤
│ • #3 Qwen3.8-Flash-Next (ttl 30m)   │   │ • #4  Qwen4-35B-A3B (8 slots, 262k) │
│   (stays loaded while gpu13 swaps)  │   │ • #3b Qwen3.8-Flash-Next #2 (2x200k)│
└─────────────────────────────────────┘   └─────────────────────────────────────┘
                                       │
                                       ▼
┌───────────────────────────────────────────────────────────────────────────────┐
│ Exclusive Group (automatically unloads both gpu02 and gpu13 when requested)   │
│ • #1  DeepSeek-V4.1-Flash-1214 (4 GPU TP=4, 256k ctx)                         │
│ • #2  Mistral 5 Nano 95B       (4 GPU TP=4, 262k ctx)                         │
│ • #4b Qwen4-35B-A3B x4         (4 GPU TP=4, 16 slots × 262k ctx)              │
│ • #5  Bielik 11B               (1 GPU Vulkan, 32k ctx)                        │
└───────────────────────────────────────────────────────────────────────────────┘
```

---

## Per-Model Configuration & Optimization Notes

### `#1` DeepSeek-V4.1-Flash-1214 Uncensored (`deepseek-v4.1-flash-tp4`)
- **Config:** [`llama-swap/maya/deepseek-v4.1-tp4.json`](llama-swap/maya/deepseek-v4.1-tp4.json)
- **Key settings:** `--gpus 0,2,1,3 --tp 4 --max-context 262144 --prefill-chunk 2048 --dspark on --suffix-draft 10` + `DS4_INDEX_TC_GFX12=1` (RDNA 4 WMMA indexer).
- **Why this setup:** DeepSeek-V4.1's FP4 compressed KV across 4 KV source layers uses only **58.1 MiB/GPU** at `262144` (256k) context (0 MB GTT spillover, 14,191/15,360 experts in VRAM, 45 s load). Enabling `DS4_INDEX_TC_GFX12=1` lifted `chat x1` from 90.4 → **97.5 tok/s** (+7.9%), `code16k x1` from 108.9 → **123.4 tok/s** (+13.3%), and 11.5k-token prefill from 728 → **800 pp/s** (+9.9%). `--prefill-chunk 2048` prevents 4-GPU transient power spikes from tripping the PSU at `250 W/card`.
- **Note:** The older `#5` TP2-safe fallback (`deepseek-v4.1-tp2.json`) was retired once TP4 proved PSU-safe and 35–65% faster.

### `#2` Mistral 5 Nano 95B Uncensored (`mistral-5-nano-95b-uncensored`)
- **Config:** [`llama-swap/maya/mistral-5-nano-95b-tp4.json`](llama-swap/maya/mistral-5-nano-95b-tp4.json)
- **Key settings:** `--gpus 0,2,1,3 --tp 4 --max-context 262144` (Heretic MXFP4_MOE + MTP + lookup).
- **Why this setup:** Bridges the gap between DeepSeek-V4.1 (256k ctx, ~97.5–123.4 tok/s, 45 s load) and Qwen3.8 (200k ctx, 200+ tok/s) with a 262k window and 18 s cold start.

### `#3` & `#3b` Qwen3.8-Flash-Next Uncensored (`qwen3.8-flash-next-uncensored` & `-2`)
- **Config:** [`llama-swap/radiance/flashnext.compose.yml`](llama-swap/radiance/flashnext.compose.yml)
- **Key settings:** `radiance:2.9.0`, `KVDT=i8`, `VISION=ram`, `HOSTPOOL=12288`, `NSPEC=6`, `draft-window=adaptive`, `draft-hybrid=on`, `MBT=8192`.
- **`#3` vs `#3b`:**
  - `#3` runs on the **two PCIe Gen5 x8 slots (`0,2`)** with `NGRAM=ram` (~66 GB RAM) for maximum single-stream speed (`199–226 chat / 242–283 code tok/s`) and `ttl: 1800` (30 min).
  - `#3b` runs on the **two PCIe Gen5 x4 slots (`1,3`)** with `NGRAM=disk` (~19 GB RAM) so both instances fit inside 128 GB RAM simultaneously without swapping, giving 4 concurrent 200k slots across all 4 GPUs.

### `#4` & `#4b` Qwen4-35B-A3B Uncensored (`qwen4-35b-a3b-uncensored` & `-x4`)
- **Config:** [`llama-swap/radiance/qwen4-35b.compose.yml`](llama-swap/radiance/qwen4-35b.compose.yml)
- **Replaces:** `Qwen3.6-35B-A3B` (2 GPU and 4 GPU `x4`) and `Gemma 4 26B-A4B` (1 GPU and 2 GPU pool) — smarter, 2× context (`262k` vs `131k`), native vision, uncensored via runtime control vector, and **~1.7×–2× faster**.
- **Optimization A/B findings (2026-12-19, `bench_stream.py`, temp `0.6`, top_p `0.95`, top_k `20`):**
  - `DFlash2` requires `NSPEC + 1` to be a power of 2 (`NSPEC=3` → block 4; `NSPEC=7` → block 8).
  - **`NSPEC=3` with Radiance defaults** beat both `NSPEC=7` (`-4.8%` chat x1, `-30.0%` code16k x4) and `NSPEC=3 + draft-hybrid/adaptive/MBT=8192` (`-7.0%` chat x1, `-38.5%` code16k x4).
  - **2-GPU (`#4`, `GPUS=1,3`, `TP=2`, `SEQS=8`):** `238–249` chat x1, `327–335` code16k x1, `581` chat x4, `743` code16k x4.
  - **4-GPU (`#4b`, `GPUS=0,2,1,3`, `TP=4`, `SEQS=16`):** `283–310` chat x1, `369–389` code16k x1, `738` chat x4, `1,431` code16k x4, **`1,071` chat x8**, **`3,146` code16k x8** (393 tok/s per stream × 8).
- **Backward-compatibility aliases:** `qwen3.6`, `qwen36`, `qwen3.6-35b-a3b` route to `#4`; `qwen3.6-35b-a3b-x4`, `qwen3.6-pool`, `qwen36-x4` route to `#4b`.

### `#5` Bielik 11B (`bielik-11b`)
- **Engine:** `llama.cpp` Vulkan (`GGML_VK_VISIBLE_DEVICES=0`, `Q8_0`, `32k` ctx, `--load-mode dio`, `--ubatch-size 2048`).
- **Purpose:** Fast, natural Polish writing when English-centric MoE models sound translated.
