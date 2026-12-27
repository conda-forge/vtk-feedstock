setlocal EnableDelayedExpansion

mkdir build
cd build

:: remove -GL from CXXFLAGS
set "CXXFLAGS=-MD"

set PYTHON_MAJOR_VERSION=%PY_VER:~0,1%

:: VTK_BUILD_PYI_FILES is off as the .pyi files are generated after the install, see below
cmake .. -G "Ninja" ^
    -Wno-dev ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%" ^
    -DCMAKE_INSTALL_LIBDIR="Library/lib" ^
    -DCMAKE_INSTALL_BINDIR="Library/bin" ^
    -DCMAKE_INSTALL_INCLUDEDIR="Library/include" ^
    -DCMAKE_INSTALL_DATAROOTDIR="Library/share" ^
    -DCMAKE_INSTALL_PREFIX="%PREFIX%" ^
    -DVTK_PYTHON_SITE_PACKAGES_SUFFIX="Lib/site-packages" ^
    -DBUILD_TESTING:BOOL=OFF ^
    -DBUILD_SHARED_LIBS:BOOL=ON ^
    -DVTK_WRAP_PYTHON:BOOL=ON ^
    -DVTK_WRAP_SERIALIZATION:BOOL=ON ^
    -DVTK_PYTHON_VERSION:STRING="%PYTHON_MAJOR_VERSION%" ^
    -DPython3_FIND_STRATEGY=LOCATION ^
    -DPython3_ROOT_DIR="%PREFIX%" ^
    -DVTK_BUILD_PYI_FILES:BOOL=OFF ^
    -DVTK_HAS_FEENABLEEXCEPT:BOOL=OFF ^
    -DVTK_SMP_ENABLE_TBB:BOOL=ON ^
    -DVTK_USE_EXTERNAL:BOOL=ON ^
    -DVTK_ENABLE_VISKORES_OVERRIDES:BOOL=ON ^
    -DVTK_MODULE_ENABLE_VTK_AcceleratorsVTKmFilters:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_cli11:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_FiltersParallelDIY2:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_FiltersParallelStatistics:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_FiltersParallelVerdict:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOAvmesh:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOFFMPEG:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_ImagingOpenGL2:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOGeoJSON:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingExternal:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingOpenXR:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingVR:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingWebXR:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOH5part:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOH5Rage:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOOMF:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOParallelExodus:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOParallelLSDyna:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOPIO:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOTRUCHAS:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOVPIC:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingMatplotlib:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingParallel:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingVolumeAMR:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_WebCore:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_WebGLExporter:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_WebPython:STRING=YES ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_fast_float:BOOL=ON ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_libharu:BOOL=ON ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_pegtl:BOOL=OFF ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_exprtk:BOOL=ON ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_fmt:BOOL=ON ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_cgns:BOOL=ON ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_ioss:BOOL=OFF ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_token:BOOL=OFF ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_verdict:BOOL=OFF ^
    -DVTK_MODULE_USE_EXTERNAL_VTK_scn:BOOL=OFF ^
    -DVTK_MODULE_ENABLE_VTK_IOXdmf2:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_IOXdmf3:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_GUISupportQt:STRING=YES ^
    -DVTK_MODULE_ENABLE_VTK_RenderingQt:STRING=YES ^
    -DLZMA_LIBRARY="%LIBRARY_PREFIX%/lib/lzma.lib" ^
    !VTK_ARGS!
if errorlevel 1 exit 1

ninja install -j %CPU_COUNT%
if errorlevel 1 exit 1

REM Generate the .pyi files from the installed modules. generate_pyi.py adds every directory in
REM PATH to the DLL search path, in no defined order, so DLLs of the CI image can be loaded instead
REM of ours: only keep the directories we need in PATH.
setlocal
set "PATH=%PREFIX%;%LIBRARY_BIN%;%SystemRoot%\System32;%SystemRoot%"
"%PREFIX%\python.exe" -B -m vtkmodules.generate_pyi -p vtkmodules
if errorlevel 1 exit 1
endlocal

REM Move vtkIOFFMPEG files to a staging directory for the vtk-io-ffmpeg subpackage
for %%d in ("%PREFIX%\..\..") do set "FFMPEG_BASE=%%~fd"
set "HDF5_VARIANT=%~1"
set "FFMPEG_DIR=%FFMPEG_BASE%\vtk_ffmpeg_dir_%PKG_VERSION%_%PY_VER%_%HDF5_VARIANT%"
echo FFMPEG_BASE=%FFMPEG_BASE%
echo FFMPEG_DIR=%FFMPEG_DIR%
mkdir "%FFMPEG_DIR%"
for /r "%PREFIX%" %%f in (*vtkIOFFMPEG*) do (
    set "src=%%f"
    set "rel=!src:%PREFIX%\=!"
    echo Staging %%f -^> !FFMPEG_DIR!\!rel!
    for %%d in ("!FFMPEG_DIR!\!rel!") do mkdir "%%~dpd" 2>nul
    move "%%f" "!FFMPEG_DIR!\!rel!"
)
if errorlevel 1 exit 1

REM The egg-info file is necessary because some packages,
REM like mayavi, have a __requires__ in their __init__.py,
REM which means pkg_resources needs to be able to find vtk.
REM See https://setuptools.readthedocs.io/en/latest/pkg_resources.html#workingset-objects

set egg_info=%SP_DIR%\vtk-%PKG_VERSION%.egg-info
echo>%egg_info% Metadata-Version: 2.1
echo>>%egg_info% Name: vtk
echo>>%egg_info% Version: %PKG_VERSION%
echo>>%egg_info% Summary: VTK is an open-source toolkit for 3D computer graphics, image processing, and visualization
echo>>%egg_info% Platform: UNKNOWN

if errorlevel 1 exit 1

REM The METADATA file is necessary to ensure that pip list shows the pip package installed by conda
REM The INSTALLER file is necessary to ensure that pip list shows that the package is installed by conda
REM See https://packaging.python.org/specifications/recording-installed-packages/
REM and https://packaging.python.org/en/latest/specifications/core-metadata/#core-metadata

mkdir "%SP_DIR%/vtk-%PKG_VERSION%.dist-info"

set metadata_file=%SP_DIR%\vtk-%PKG_VERSION%.dist-info\METADATA
echo>%metadata_file% Metadata-Version: 2.1
echo>>%metadata_file% Name: vtk
echo>>%metadata_file% Version: %PKG_VERSION%
echo>>%metadata_file% Summary: VTK is an open-source toolkit for 3D computer graphics, image processing, and visualization

set installer_file=%SP_DIR%\vtk-%PKG_VERSION%.dist-info\INSTALLER
echo>%installer_file% conda
