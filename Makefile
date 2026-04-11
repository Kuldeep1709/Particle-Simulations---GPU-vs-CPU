# Compiler settings
CXX = g++
NVCC = nvcc

# Flags
CXXFLAGS = -O2
SFML_LIBS = -lsfml-graphics -lsfml-window -lsfml-system

# Targets
CPU_TARGET = cpu_sim
GPU_TARGET = gpu_sim

# Source files
CPU_SRC = cpu_simulation.cpp
GPU_SRC = gpu_simulation.cu

all: cpu gpu

cpu:
	$(CXX) $(CPU_SRC) $(CXXFLAGS) -o $(CPU_TARGET) $(SFML_LIBS)

gpu:
	$(NVCC) $(GPU_SRC) $(CXXFLAGS) -o $(GPU_TARGET) $(SFML_LIBS)

run_cpu: cpu
	./$(CPU_TARGET)

run_gpu: gpu
	./$(GPU_TARGET)

clean:
	rm -f $(CPU_TARGET) $(GPU_TARGET)