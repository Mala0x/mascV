# Tests

mascTS stands for mascTestSuite. This folder will contain the live view debugging and testing suite I am developing for the riscV softcore. This piece of software will help me test all the parts of the cpu with stuff like c programs and assembly programs. It will have complete debugging tools and imgui integration for all the debugging views.

This means that when there is a change in fpga code this piece of software needs to be recompiled but the usage of the assembly and c files will be able to hot reload and compile the programs on the go.

This program uses sdl3 & imgui for the third party libraries, the rest will be programmed by myself. This means that when you want to compile this program you will need headers for both libraries & installed make on your system because building requires make.