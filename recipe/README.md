# VTK

## VTK as a dependency

C++ projects that use `find_package(VTK)` should depend on `vtk-devel`, which adds the development packages that VTK's CMake files look for. Python projects only need `vtk` (or `vtk-base`, which omits FFMPEG).

Projects that depend on VTK should add a `yum_requirements.txt` file like `recipe/yum_requirements.txt` in the vtk-feedstock. Without this file, the Linux build fails with `ImportError: No module named vtkRenderingOpenGLPython`.
