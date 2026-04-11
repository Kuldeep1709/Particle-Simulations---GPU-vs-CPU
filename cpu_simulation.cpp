#include <SFML/Graphics.hpp>
#include <vector>
#include <cmath>
#include <random>
#include <iostream>

struct Particle {
    float x, y;
    float vx, vy;
};

#define WIDTH 500
#define HEIGHT 500

const float DT = 0.01f;
const float FORCE = -50000.0f;
const float EPSILON = 0.001f;

std::vector<Particle> particles;

void initParticles(int N)
{
    std::random_device rd;
    std::mt19937 gen(rd());
    std::uniform_real_distribution<float> xdist(0, WIDTH);
    std::uniform_real_distribution<float> ydist(0, HEIGHT);

    particles.resize(N);
    for (int i = 0; i < N; i++)
    {
        particles[i].x = xdist(gen);
        particles[i].y = ydist(gen);
        particles[i].vx = 0.0f;
        particles[i].vy = 0.0f;
    }
}

void updateParticlesCPU(int N)
{
    for (int i = 0; i < N; i++)
    {
        float fx = 0.0f;
        float fy = 0.0f;
        float xi = particles[i].x;
        float yi = particles[i].y;

        for (int j = 0; j < N; j++)
        {
            if (i == j) continue;
            float dx = particles[j].x - xi;
            float dy = particles[j].y - yi;
            float dist2  = dx * dx + dy * dy + EPSILON;
            float dist3  = 1.0f / dist2;
            float invDist = 1.0f / sqrtf(dist2);
            float force  = FORCE * dist3;
            fx += force * dx * invDist;
            fy += force * dy * invDist;
        }

        particles[i].vx += fx * DT;
        particles[i].vy += fy * DT;
        particles[i].x  += particles[i].vx * DT;
        particles[i].y  += particles[i].vy * DT;

        if (particles[i].x < 0)      { particles[i].x = 0.001f;          particles[i].vx *= -1; }
        if (particles[i].x > WIDTH)  { particles[i].x = WIDTH  - 0.001f; particles[i].vx *= -1; }
        if (particles[i].y < 0)      { particles[i].y = 0.001f;          particles[i].vy *= -1; }
        if (particles[i].y > HEIGHT) { particles[i].y = HEIGHT - 0.001f; particles[i].vy *= -1; }
    }

    float radius = 5.0f;
    for (int i = 0; i < N; i++)
    {
        for (int j = i + 1; j < N; j++)
        {
            float dx   = particles[j].x - particles[i].x;
            float dy   = particles[j].y - particles[i].y;
            float dist = sqrtf(dx * dx + dy * dy);

            if (dist < 2 * radius && dist > 0)
            {
                float nx  = dx / dist;
                float ny  = dy / dist;
                float dvx = particles[i].vx - particles[j].vx;
                float dvy = particles[i].vy - particles[j].vy;
                float dot = dvx * nx + dvy * ny;

                if (dot > 0)
                {
                    particles[i].vx -= dot * nx;
                    particles[i].vy -= dot * ny;
                    particles[j].vx += dot * nx;
                    particles[j].vy += dot * ny;
                }
            }
        }
    }
}

int main()
{
    int N = 50;
    initParticles(N);

    sf::RenderWindow window(
        sf::VideoMode(WIDTH, HEIGHT),
        "CPU Particle Simulation"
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

        updateParticlesCPU(N);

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

    return 0;
}