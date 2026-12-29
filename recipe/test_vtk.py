import importlib.metadata
import os

import vtk

# If this fails it raises a PackageNotFoundError exception
importlib.metadata.version('vtk')

# Without a display, VTK renders with EGL, which needs mesa-llvmpipe if there is no GPU.

# test libpng, since this was causing trouble in OSX previously
source = vtk.vtkCubeSource()

mapper = vtk.vtkPolyDataMapper()
mapper.SetInputConnection(source.GetOutputPort())

actor = vtk.vtkActor()
actor.SetMapper(mapper)

renderer = vtk.vtkRenderer()
renderer.AddActor(actor)

window = vtk.vtkRenderWindow()
window.AddRenderer(renderer)
window.SetSize(500, 500)
window.Render()

window_filter = vtk.vtkWindowToImageFilter()
window_filter.SetInput(window)
window_filter.Update()

writer = vtk.vtkPNGWriter()
writer.SetFileName('cube.png')
writer.SetInputData(window_filter.GetOutput())
writer.Write()

# the cube must be visible: more than one colour in the image
scalars = window_filter.GetOutput().GetPointData().GetScalars()
assert scalars.GetRange(0)[0] != scalars.GetRange(0)[1], 'nothing was rendered'

# test for https://gitlab.kitware.com/vtk/vtk/-/issues/19258
# test from https://gitlab.archlinux.org/archlinux/packaging/packages/paraview/-/issues/4#note_166231
reader = vtk.vtkXMLUnstructuredGridReader()
reader.SetFileName(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tests', 'ref.vtu'))
reader.Update()
points = reader.GetOutput().GetPoints()
# this will be None with expat 2.6
assert points is not None
assert points.GetNumberOfPoints() == 500
