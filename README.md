# Particle Simulation

> Developed for **IISc Open Day** to demonstrate real-time N-body particle simulation and explore performance differences between CPU and GPU computing architectures using SFML for rendering.

---

## Demo

> *Here are the demo simulations for different particles*
[Demo Simulations](https://indianinstituteofscience-my.sharepoint.com/:f:/g/personal/kuldeepjatav_iisc_ac_in/IgCUGVCaiMQ_TII2ncvheHq1ATtCxTUQzmXCZuW2zcQtjv4?e=hHRMKb)


---

## Overview

This project implements an **N-body gravitational repulsion simulation** where each particle exerts a repulsive force on every other particle. The same physics is implemented twice, once on the **CPU** (serial) and once on the **GPU** (parallel via CUDA), so we can directly compare real-time frame rates and scalability as the particle count grows.

Both versions use **SFML** for windowed rendering, with particles color-coded by their instantaneous speed (blue = slow, red = fast).

---

## Physics & Force Model

### Repulsive Inverse-Square Force

Each particle pair `(i, j)` interacts through a **softened inverse-square repulsive force**:

$$F_{ij} = \frac{FORCE} {(|r_{ij}|² + ε) \times \hat{r}_{ij}}$$

Where:

| Symbol | Value | Meaning |
|--------|-------|---------|
| `FORCE` | −50000 | Force constant (negative denotes repulsive) |
| $$r_{ij} $$ | — | Displacement vector from particle i to particle j |
| $$(r_{ij})^2$$ | $$dx²+dy²$$ | Squared distance between particles |
| `ε` (EPSILON) | 0.001 | Softening factor prevents zero distance case|
| `r̂_ij` | — | Unit vector along displacement|

### Per Particle Force Accumulation

For each particle `i`, the net force is the sum over all other particles `j`:

$$f_{x_i} = \sum_{j \ne i} \frac{\text{FORCE} \cdot dx}{(dist^2 + \epsilon)^{3/2}}$$

$$f_{y_i} = \sum_{j \ne i} \frac{\text{FORCE} \cdot dy}{(dist^2 + \epsilon)^{3/2}}$$

This is computed by decomposing the force magnitude and direction:

```cpp
float dist2  = dx*dx + dy*dy + EPSILON;   // softened squared distance
float dist3  = 1.0f / dist2;              // 1 / r²
float invDist = rsqrtf(dist2);            // 1 / r   (GPU fast intrinsic)
float force  = FORCE * dist3;             // F / r²

fx += force * dx * invDist;              // = F * dx / r³
fy += force * dy * invDist;              // = F * dy / r³
```

### Time Integration

Velocities and positions are updated each timestep `DT = 0.01`:

```
v(t+1) = v(t) + F(t) · DT
x(t+1) = x(t) + v(t+1) · DT
```

### Boundary Conditions

Particles are confined to the `[0, WIDTH] × [0, HEIGHT]` box with **elastic wall collisions** — the normal velocity component is negated on contact:

```cpp
if (x < 0)      { x = 0.001;       vx *= -1; }
if (x > WIDTH)  { x = WIDTH-0.001; vx *= -1; }
if (y < 0)      { y = 0.001;       vy *= -1; }
if (y > HEIGHT) { y = HEIGHT-0.001;vy *= -1; }
```

---

## Simulation Parameters

| Parameter | Value |
|-----------|-------|
| Window size | 500 × 500 px |
| Timestep (DT) | 0.01 |
| Force constant | −50000 (repulsive) |
| Softening ε | 0.001 |
| Default particles (N) | 50 |
| Framerate cap | 60 FPS |
| Initial velocity | 0 (particles start at rest) |

---

## Implementations

### CPU Version (`cpu_simulation.cpp`)

The CPU implementation uses a straightforward **O(N²) double loop** executed serially on a single thread:

```
for each particle i:
    accumulate forces from all j ≠ i
    update velocity and position
```

### GPU Version (`gpu_simulation.cu`)

The GPU implementation maps each particle `i` to a **CUDA thread**, so all N force accumulations run in parallel across thousands of GPU cores:

```
GPU Grid:  blocks × 256 threads
Thread i:  accumulate forces from all j ≠ i → update v, x
```

Key steps each frame:
1. `cudaMemcpy` — upload particle state from host RAM to GPU VRAM
2. `updateParticlesKernel<<<blocks, threads>>>` — parallel physics update
3. `cudaDeviceSynchronize` — wait for GPU to finish
4. `cudaMemcpy` — download updated state back to host for rendering

> **Note:** The current implementation copies particle data to/from the GPU every frame. For very large N, keeping data resident on the GPU and rendering directly from VRAM (e.g., with CUDA-OpenGL interop) would eliminate this bottleneck entirely.

---

## Complexity

| | CPU | GPU |
|--|-----|-----|
| Force computation | O(N²) serial | O(N²) parallel (N threads each do O(N) work) |
| Effective time per frame | O(N²) | O(N) with sufficient GPU cores |
| Memory transfers | None | O(N) each frame (host ↔ device) |

---

## Dependencies

| Dependency | Purpose |
|------------|---------|
| [SFML](https://www.sfml-dev.org/) ≥ 2.5 | Window creation, rendering, event handling |
| [CUDA Toolkit](https://developer.nvidia.com/cuda-toolkit) ≥ 10.0 | GPU kernel compilation and runtime (GPU version only) |
| C++17 compiler | `g++` or `nvcc` |

---

## Build & Run

### CPU Version

```bash
g++ -O2 -o cpu_sim cpu_simulation.cpp -lsfml-graphics -lsfml-window -lsfml-system
./cpu_sim
```

### GPU Version

```bash
nvcc -O2 -o gpu_sim gpu_simulation.cu -lsfml-graphics -lsfml-window -lsfml-system
./gpu_sim
```

> I have added Makefile as well you can use that as well to run the simulation.

## Observations

- For small $$N (< 100)$$, the CPU and GPU perform comparably GPU overhead from memory transfers dominates.
- For larger $$N (> 300)$$, the GPU version maintains smooth 60 FPS while the CPU version slows down significantly, demonstrating the parallelism advantage of CUDA.
- All particles starting at rest ($$v=0$$) and experiencing only repulsive forces causes them to rapidly spread across the box from their random initial positions.

---

## Acknowledgements

Developed as a demonstration project for the **IISc Open Day**, aimed at making GPU parallel computing concepts accessible to a general audience through interactive real-time simulation.
