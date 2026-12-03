#include <SDL3/SDL.h>
#include <SDL3/SDL_events.h>
#include <imgui/imgui.h>
#include <imgui/backends/imgui_impl_sdl3.h>
#include <imgui/backends/imgui_impl_sdlrenderer3.h>

#include <print>
#include <vector>
#include <string>
#include <filesystem>

void get_valid_programs() {

    const std::filesystem::path target_path{"."};

    for (auto const& dir_entry : std::filesystem::directory_iterator{target_path}) {
        if (std::filesystem::is_regular_file(dir_entry.path())) {
            std::println("{}", dir_entry.path().filename().string());
            // Okay so this works for actually getting the files in the current folder
            // I need to check which files are assembly or c and to an on the fly compilation
            // of those files into riscv assembly and i need an output terminal screen
            // to see if anything failed and if it did why it failed.
        }
    }

}

int main() {

    SDL_Window* window = nullptr;
    SDL_Renderer* renderer = nullptr;
    SDL_Event event;

    if (SDL_SetAppMetadata("mascTS", "0.0.1", "com.mala.mascTS")) {
        std::println("SDL_SetAppMetadata has succeeded!");
    }

    if (!SDL_Init(SDL_INIT_VIDEO)) {
        std::println("SDL_Init failed: {}", SDL_GetError());
        return 1;
    }
    std::println("SDL_INIT_VIDEO has succeeded!");

    if (!SDL_CreateWindowAndRenderer("mascTS", 1200, 800, SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY, &window, &renderer)) {
        std::println("SDL_CreateWindowAndRenderer failed: {}", SDL_GetError());
        SDL_Quit();
        return 1;
    }
    std::println("SDL_CreateWindowAndRenderer has succeeded!");
    SDL_SetRenderVSync(renderer, 1);

    // Setup Dear ImGui context
    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;

    ImGui::StyleColorsDark();

    // Setup Platform/Renderer backends
    ImGui_ImplSDL3_InitForSDLRenderer(window, renderer);
    ImGui_ImplSDLRenderer3_Init(renderer);

    bool running = true;

    while (running) {
        while (SDL_PollEvent(&event)) {
            ImGui_ImplSDL3_ProcessEvent(&event);

            if (event.type == SDL_EVENT_QUIT) {
                running = false;
            }
            if (event.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED && event.window.windowID == SDL_GetWindowID(window)) {
                running = false;
            }
            if (event.type == SDL_EVENT_KEY_DOWN && event.key.key == SDLK_ESCAPE) {
                running = false;
            }
        }

        if (SDL_GetWindowFlags(window) & SDL_WINDOW_MINIMIZED) {
            SDL_Delay(10);
            continue;
        }

        // Start the Dear ImGui frame
        ImGui_ImplSDLRenderer3_NewFrame();
        ImGui_ImplSDL3_NewFrame();
        ImGui::NewFrame();

        ImGui::Begin("Load program & ram viewer");
        ImGui::Text("Load programs");
        get_valid_programs();
        ImGui::End();

        // Rendering
        ImGui::Render();
        SDL_SetRenderScale(renderer, io.DisplayFramebufferScale.x, io.DisplayFramebufferScale.y);
        SDL_SetRenderDrawColor(renderer, 125, 125, 125, 255);
        SDL_RenderClear(renderer);
        ImGui_ImplSDLRenderer3_RenderDrawData(ImGui::GetDrawData(), renderer);
        SDL_RenderPresent(renderer);
    }

    // Cleanup
    ImGui_ImplSDLRenderer3_Shutdown();
    ImGui_ImplSDL3_Shutdown();
    ImGui::DestroyContext();

    SDL_DestroyRenderer(renderer);
    SDL_DestroyWindow(window);
    SDL_Quit();

    return 0;
}