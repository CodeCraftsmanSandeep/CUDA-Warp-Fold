# Cuda-Warp-Fold
# Override the GPU architecture if needed, for example:
#   make ARCH=sm_80

NVCC      ?= nvcc
CXX       ?= g++
ARCH      ?= sm_75
OPT       ?= -O3
BUILD     := build
INCLUDES  := -Iinclude -Iinclude/cccl/cub -Iinclude/cccl/thrust -Iinclude/cccl/libcudacxx/include
NVCCFLAGS := $(OPT) -arch=$(ARCH) $(INCLUDES)
CXXFLAGS  := $(OPT) -std=c++17

REDUCTION_MODULES := addition min gcd bitwise_xor
PAIR_MODULES      := dot_product l1_norm l2_norm linf_norm

.PHONY: all help check-nvcc check-cccl generator reduction \
	addition min gcd bitwise_xor \
	dot_product l1_norm l2_norm linf_norm frobenius_norm \
	clean demo check

all: check-nvcc check-cccl reduction $(PAIR_MODULES) frobenius_norm

help:
	@echo "Cuda-Warp-Fold build targets"
	@echo "  make                    Build every kernel"
	@echo "  make addition           Build addition reduction kernels"
	@echo "  make dot_product        Build dot-product kernels"
	@echo "  make l1_norm            Build L1 norm kernels"
	@echo "  make generator          Build the input generator"
	@echo "  make demo               Build, generate a small input, and run addition kernels"
	@echo "  make check              Check sources, scripts, and the CCCL submodule"
	@echo "  make clean              Remove compiled binaries"
	@echo "  make ARCH=sm_80         Compile for a different GPU architecture"
	@echo
	@echo "First run:"
	@echo "  git submodule update --init --recursive"
	@echo "  ./run.sh demo"

check-nvcc:
	@command -v $(NVCC) >/dev/null 2>&1 || { \
		echo "nvcc not found. Install the CUDA toolkit and put nvcc on PATH."; \
		exit 1; \
	}

check-cccl:
	@test -f include/cccl/cub/cub/cub.cuh || { \
		echo "CCCL headers not found. Run: git submodule update --init --recursive"; \
		exit 1; \
	}

generator: $(BUILD)/input_generator

$(BUILD)/input_generator: tools/input_generator.cpp
	@mkdir -p $(BUILD)
	$(CXX) $(CXXFLAGS) tools/input_generator.cpp -o $(BUILD)/input_generator

# ----- Reduction: one input file -----

define BUILD_REDUCTION
$(1): check-nvcc check-cccl
	@mkdir -p $(BUILD)/reduction/$(1)
	$(NVCC) $(NVCCFLAGS) src/reduction/$(1)/src.cu src/reduction/$(1)/grid_stride.cu  -o $(BUILD)/reduction/$(1)/grid_stride
	$(NVCC) $(NVCCFLAGS) src/reduction/$(1)/src.cu src/reduction/$(1)/block_stride.cu -o $(BUILD)/reduction/$(1)/block_stride
	$(NVCC) $(NVCCFLAGS) src/reduction/$(1)/src.cu src/reduction/$(1)/warp_stride.cu  -o $(BUILD)/reduction/$(1)/warp_stride
	$(NVCC) $(NVCCFLAGS) src/reduction/$(1)/thrust.cu -o $(BUILD)/reduction/$(1)/thrust
	$(NVCC) $(NVCCFLAGS) src/reduction/$(1)/cub.cu    -o $(BUILD)/reduction/$(1)/cub
endef

$(foreach module,$(REDUCTION_MODULES),$(eval $(call BUILD_REDUCTION,$(module))))

reduction: $(REDUCTION_MODULES)

# ----- Two-vector kernels -----

define BUILD_PAIR
$(1): check-nvcc check-cccl
	@mkdir -p $(BUILD)/$(1)
	$(NVCC) $(NVCCFLAGS) src/$(1)/src.cu src/$(1)/grid_stride.cu  -o $(BUILD)/$(1)/grid_stride
	$(NVCC) $(NVCCFLAGS) src/$(1)/src.cu src/$(1)/block_stride.cu -o $(BUILD)/$(1)/block_stride
	$(NVCC) $(NVCCFLAGS) src/$(1)/src.cu src/$(1)/warp_stride.cu  -o $(BUILD)/$(1)/warp_stride
	$(NVCC) $(NVCCFLAGS) src/$(1)/thrust.cu -o $(BUILD)/$(1)/thrust
	$(NVCC) $(NVCCFLAGS) src/$(1)/cub.cu    -o $(BUILD)/$(1)/cub
	$(NVCC) $(NVCCFLAGS) src/$(1)/host_compute.cu -o $(BUILD)/$(1)/host_compute
endef

$(foreach module,$(PAIR_MODULES),$(eval $(call BUILD_PAIR,$(module))))

frobenius_norm: check-nvcc
	@mkdir -p $(BUILD)/frobenius_norm
	$(NVCC) $(NVCCFLAGS) src/frobenius_norm/src.cu src/frobenius_norm/grid_stride.cu  -o $(BUILD)/frobenius_norm/grid_stride
	$(NVCC) $(NVCCFLAGS) src/frobenius_norm/src.cu src/frobenius_norm/block_stride.cu -o $(BUILD)/frobenius_norm/block_stride
	$(NVCC) $(NVCCFLAGS) src/frobenius_norm/src.cu src/frobenius_norm/warp_stride.cu  -o $(BUILD)/frobenius_norm/warp_stride
	$(NVCC) $(NVCCFLAGS) src/frobenius_norm/host_compute.cu -o $(BUILD)/frobenius_norm/host_compute

demo:
	./run.sh demo

check:
	@bash scripts/check_repo.sh

clean:
	rm -rf $(BUILD)
	find . -name '*.out' -not -path './include/cccl/*' -delete
