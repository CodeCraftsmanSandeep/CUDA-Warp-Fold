# CudaWrapfold
# Override the GPU architecture if needed, for example:
#   make ARCH=sm_80

NVCC      ?= nvcc
CXX       ?= g++
ARCH      ?= sm_75
OPT       ?= -O3
INCLUDES  := -Iinclude -Iinclude/cccl/cub -Iinclude/cccl/thrust -Iinclude/cccl/libcudacxx/include
NVCCFLAGS := $(OPT) -arch=$(ARCH) $(INCLUDES)
CXXFLAGS  := $(OPT) -std=c++17

.PHONY: all help check-nvcc check-cccl generator \
	Addition BitwiseXOR GCD Min \
	DotProduct L1Norm L2Norm LInfNorm Frobenius \
	clean demo check

all: check-nvcc check-cccl Addition BitwiseXOR GCD Min DotProduct L1Norm L2Norm LInfNorm Frobenius

help:
	@echo "CudaWrapfold build targets"
	@echo "  make                 Build every kernel"
	@echo "  make Addition        Build addition reduction kernels"
	@echo "  make DotProduct      Build dot-product kernels"
	@echo "  make L1Norm          Build L1 norm kernels"
	@echo "  make generator       Build the input generator"
	@echo "  make demo            Build, generate a small input, and run addition kernels"
	@echo "  make check           Check sources, scripts, and the CCCL submodule"
	@echo "  make clean           Remove compiled binaries"
	@echo "  make ARCH=sm_80      Compile for a different GPU architecture"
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

generator: input_generator

input_generator: input_generator.cpp
	$(CXX) $(CXXFLAGS) input_generator.cpp -o input_generator

# ----- Reduction: one input file -----

define BUILD_REDUCTION
$(1): check-nvcc check-cccl
	$(NVCC) $(NVCCFLAGS) Reduction/$(1)/src.cu Reduction/$(1)/gridStride.cu  -o Reduction/$(1)/gridStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/$(1)/src.cu Reduction/$(1)/blockStride.cu -o Reduction/$(1)/blockStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/$(1)/src.cu Reduction/$(1)/warpStride.cu  -o Reduction/$(1)/warpStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/$(1)/thrust$(1).cu -o Reduction/$(1)/thrust$(1).out
	$(NVCC) $(NVCCFLAGS) Reduction/$(1)/CUB$(1).cu    -o Reduction/$(1)/CUB$(1).out
endef

$(eval $(call BUILD_REDUCTION,Addition))

BitwiseXOR: check-nvcc check-cccl
	$(NVCC) $(NVCCFLAGS) Reduction/BitwiseXor/src.cu Reduction/BitwiseXor/gridStride.cu  -o Reduction/BitwiseXor/gridStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/BitwiseXor/src.cu Reduction/BitwiseXor/blockStride.cu -o Reduction/BitwiseXor/blockStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/BitwiseXor/src.cu Reduction/BitwiseXor/warpStride.cu  -o Reduction/BitwiseXor/warpStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/BitwiseXor/thrustXOR.cu -o Reduction/BitwiseXor/thrustXOR.out
	$(NVCC) $(NVCCFLAGS) Reduction/BitwiseXor/CUBXOR.cu    -o Reduction/BitwiseXor/CUBXOR.out

GCD: check-nvcc check-cccl
	$(NVCC) $(NVCCFLAGS) Reduction/GCD/src.cu Reduction/GCD/gridStride.cu  -o Reduction/GCD/gridStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/GCD/src.cu Reduction/GCD/blockStride.cu -o Reduction/GCD/blockStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/GCD/src.cu Reduction/GCD/warpStride.cu  -o Reduction/GCD/warpStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/GCD/thrustGCD.cu -o Reduction/GCD/thrustGCD.out
	$(NVCC) $(NVCCFLAGS) Reduction/GCD/CUBGCD.cu    -o Reduction/GCD/CUBGCD.out

Min: check-nvcc check-cccl
	$(NVCC) $(NVCCFLAGS) Reduction/Min/src.cu Reduction/Min/gridStride.cu  -o Reduction/Min/gridStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/Min/src.cu Reduction/Min/blockStride.cu -o Reduction/Min/blockStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/Min/src.cu Reduction/Min/warpStride.cu  -o Reduction/Min/warpStride.out
	$(NVCC) $(NVCCFLAGS) Reduction/Min/thrustMin.cu -o Reduction/Min/thrustMin.out
	$(NVCC) $(NVCCFLAGS) Reduction/Min/CUBMin.cu    -o Reduction/Min/CUBMin.out

# ----- Two-vector kernels -----

define BUILD_PAIR
$(1): check-nvcc check-cccl
	$(NVCC) $(NVCCFLAGS) $(1)/src.cu $(1)/gridStride.cu  -o $(1)/gridStride.out
	$(NVCC) $(NVCCFLAGS) $(1)/src.cu $(1)/blockStride.cu -o $(1)/blockStride.out
	$(NVCC) $(NVCCFLAGS) $(1)/src.cu $(1)/warpStride.cu  -o $(1)/warpStride.out
	$(NVCC) $(NVCCFLAGS) $(1)/thrust$(1).cu -o $(1)/thrust$(1).out
	$(NVCC) $(NVCCFLAGS) $(1)/CUB$(1).cu    -o $(1)/CUB$(1).out
	$(NVCC) $(NVCCFLAGS) $(1)/hostCompute.cu -o $(1)/hostCompute.out
endef

$(eval $(call BUILD_PAIR,DotProduct))
$(eval $(call BUILD_PAIR,L1Norm))
$(eval $(call BUILD_PAIR,L2Norm))
$(eval $(call BUILD_PAIR,LInfNorm))

Frobenius: check-nvcc
	$(NVCC) $(NVCCFLAGS) applications/Frobenius_norm/src.cu applications/Frobenius_norm/gridStride.cu  -o applications/Frobenius_norm/gridStride.out
	$(NVCC) $(NVCCFLAGS) applications/Frobenius_norm/src.cu applications/Frobenius_norm/blockStride.cu -o applications/Frobenius_norm/blockStride.out
	$(NVCC) $(NVCCFLAGS) applications/Frobenius_norm/src.cu applications/Frobenius_norm/warpStride.cu  -o applications/Frobenius_norm/warpStride.out
	$(NVCC) $(NVCCFLAGS) applications/Frobenius_norm/hostCompute.cu -o applications/Frobenius_norm/hostCompute.out

demo:
	./run.sh demo

check:
	@bash scripts/check_repo.sh

clean:
	find . -name '*.out' -not -path './include/cccl/*' -delete
	rm -f input_generator
