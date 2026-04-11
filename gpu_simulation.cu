#include <SFML/Graphics.hpp>
#include <vector>
#include <cmath>
#include <random>
#include <cuda_runtime.h>
#include <iostream>

struct Particle {
    float x, y;
    float vx, vy;
};

#define WIDTH 500
#define HEIGHT 500

const float DT = 0.01f;
const float FORCE = -50000.0f;
const float EPSILON = 100.0f;

std::vector<Particle> particles;
Particle* d_particles;

__global__
void updateParticlesKernel(Particle* particles, int N)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;

    if (i >= N) return;

    float fx = 0.0f;
    float fy = 0.0f;

    float xi = particles[i].x;
    float yi = particles[i].y;

    for (int j = 0; j < N; j++)
    {
        if (i == j) continue;

        float dx = particles[j].x - xi;
        float dy = particles[j].y - yi;

        float dist2 = dx * dx + dy * dy + EPSILON;
        float dist3 = 1.0f / dist2;

        float invDist = rsqrtf(dist2);

        float force = FORCE * dist3;

        fx += force * dx * invDist;
        fy += force * dy * invDist;
    }

    particles[i].vx += fx * DT;


    particles[i].vy += fy * DT;

    particles[i].x += particles[i].vx * DT;
    particles[i].y += particles[i].vy * DT;

    if (particles[i].x < 0)     { particles[i].x = 0.001;      particles[i].vx *= -1; }
    if (particles[i].x > WIDTH)  { particles[i].x = WIDTH - 0.001;  particles[i].vx *= -1; }
    if (particles[i].y < 0)     { particles[i].y = 0.001;      particles[i].vy *= -1; }
    if (particles[i].y > HEIGHT) { particles[i].y = HEIGHT - 0.001; particles[i].vy *= -1; }
}

void initParticles(int N)
{
    std::random_device rd;
    std::mt19937 gen(rd());

    std::uniform_real_distribution<float> xdist(0, WIDTH);
    std::uniform_real_distribution<float> ydist(0, HEIGHT);
    std::uniform_real_distribution<float> vdist(-50, 50);

    particles.resize(N);

    for (int i = 0; i < N; i++)
    {
        particles[i].x = xdist(gen);
        particles[i].y = ydist(gen);
        particles[i].vx = 0.0;
        particles[i].vy = 0.0;
    }

    cudaMalloc(&d_particles, N * sizeof(Particle));
}

void updateParticlesGPU(int N)
{
    cudaMemcpy(
        d_particles,
        particles.data(),
        N * sizeof(Particle),
        cudaMemcpyHostToDevice
    );

    int threads = 256;
    int blocks = (N + threads - 1) / threads;

    updateParticlesKernel<<<blocks, threads>>>(d_particles, N);

    cudaDeviceSynchronize();

    cudaMemcpy(
        particles.data(),
        d_particles,
        N * sizeof(Particle),
        cudaMemcpyDeviceToHost
    );
}

int main()
{
    int N = 50;

    initParticles(N);

    sf::RenderWindow window(
        sf::VideoMode(WIDTH, HEIGHT),
        "GPU Particle Simulation"
    );

    window.setFramerateLimit(60);

    sf::CircleShape particleShape(5);

    while (window.isOpen())
    {
        sf::Event event;

        while (window.pollEvent(event))
        {
            if (event.type == sf::Event::Closed)
                window.close();
        }

        updateParticlesGPU(N);

        window.clear(sf::Color::Black);

        for (auto &p : particles)
        {
            float speed = sqrt(p.vx * p.vx + p.vy * p.vy);

            int r = std::min(255, (int)(speed * 3));
            int b = 255 - r;

            particleShape.setFillColor(sf::Color(r, 50, b));
            particleShape.setPosition(p.x, p.y);

            window.draw(particleShape);
        }

        window.display();
    }

    cudaFree(d_particles);

    return 0;
}
