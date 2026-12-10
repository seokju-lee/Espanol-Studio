"""Regenerate the current curriculum from the preserved v8 base and v9 additions."""
import pathlib,runpy
runpy.run_path(str(pathlib.Path(__file__).with_name("expand_curriculum.py")),run_name="__main__")
