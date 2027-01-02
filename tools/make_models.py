"""Gera assets/models.bin. Uso: python3 tools/make_models.py (precisa de `pip install bpy numpy`)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit3d, models_cars, models_world, models_mundos2
kit3d.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/models.bin'), {'cars': models_cars.CARS})
