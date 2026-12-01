CXX       := g++
TARGET    := mascTS
BUILD_DIR := build

IMGUI_DIR ?= /usr/include/imgui

SDL3_CFLAGS := $(shell pkg-config --cflags sdl3)
SDL3_LIBS   := $(shell pkg-config --libs sdl3)

CXXFLAGS := -std=c++23 -Wall -Wextra -MMD -MP
INCLUDES := -I$(IMGUI_DIR) -I$(IMGUI_DIR)/backends $(SDL3_CFLAGS)
LDFLAGS  := $(SDL3_LIBS)

# Project sources
SRCS := $(wildcard *.cpp)

# Dear ImGui sources (core + SDL3 / SDLRenderer3 backends)
IMGUI_SRCS := \
	$(IMGUI_DIR)/imgui.cpp \
	$(IMGUI_DIR)/imgui_draw.cpp \
	$(IMGUI_DIR)/imgui_tables.cpp \
	$(IMGUI_DIR)/imgui_widgets.cpp \
	$(IMGUI_DIR)/backends/imgui_impl_sdl3.cpp \
	$(IMGUI_DIR)/backends/imgui_impl_sdlrenderer3.cpp

OBJS       := $(patsubst %.cpp,$(BUILD_DIR)/%.o,$(SRCS))
IMGUI_OBJS := $(patsubst %.cpp,$(BUILD_DIR)/imgui/%.o,$(notdir $(IMGUI_SRCS)))
DEPS       := $(OBJS:.o=.d) $(IMGUI_OBJS:.o=.d)

.PHONY: all debug release run test clean rebuild help

all: CXXFLAGS += -O2
all: $(TARGET)

debug: CXXFLAGS += -g -O0 -DDEBUG
debug: $(TARGET)

release: CXXFLAGS += -O3 -DNDEBUG
release: $(TARGET)

$(TARGET): $(OBJS) $(IMGUI_OBJS)
	$(CXX) $^ -o $@ $(LDFLAGS)

$(BUILD_DIR)/%.o: %.cpp | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

$(BUILD_DIR)/imgui/%.o: $(IMGUI_DIR)/%.cpp | $(BUILD_DIR)/imgui
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

$(BUILD_DIR)/imgui/%.o: $(IMGUI_DIR)/backends/%.cpp | $(BUILD_DIR)/imgui
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

$(BUILD_DIR) $(BUILD_DIR)/imgui:
	mkdir -p $@

run: all
	./$(TARGET)

test: all
	@echo "Running $(TARGET)..."
	./$(TARGET)

clean:
	rm -rf $(BUILD_DIR) $(TARGET)

rebuild: clean all

help:
	@echo "Targets:"
	@echo "  all      - Build $(TARGET) (default, -O2)"
	@echo "  debug    - Build $(TARGET) with debug symbols (-g -O0)"
	@echo "  release  - Build optimized release binary (-O3 -DNDEBUG)"
	@echo "  run      - Build and run $(TARGET)"
	@echo "  test     - Build and run $(TARGET) test suite"
	@echo "  clean    - Remove build artifacts and binary"
	@echo "  rebuild  - Clean and rebuild $(TARGET)"

-include $(DEPS)
