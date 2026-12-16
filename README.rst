NIMS
=====
NIMS is a toolbox for plotting and analyzing (nano)indentation data obtained with conical indenters.
Its main component is a MATLAB GUI that extracts the Young's modulus and hardness of bulk materials,
thin films and multilayer systems. The repository also contains Python notebooks that analyze the
bundled examples, and scripts that prepare finite-element (FEM) models.

Full online documentation: http://nims.readthedocs.org/en/latest/

Related indentation toolboxes
-----------------------------

For complementary nanoindentation workflows, see `PopIn
<https://github.com/DavidMercier/PopIn>`_ for pop-in detection and
load-displacement analysis, and `TriDiMap
<https://github.com/DavidMercier/TriDiMap>`_ for spatial mechanical-property
maps and analysis of heterogeneous materials.

Which part do I need?
---------------------

.. list-table::
   :header-rows: 1

   * - Task
     - Tool
     - Where to start
   * - Analyze your indentation data with the GUI
     - MATLAB
     - `MATLAB quick start`_
   * - Reproduce or extend the bundled examples
     - Python (Jupyter)
     - `Python notebooks`_
   * - Prepare FEM models for Abaqus or Ansys
     - MATLAB and Python scripts
     - `FEM models`_

MATLAB quick start
------------------

Requirements
~~~~~~~~~~~~

- MATLAB. The GUI checks for the Optimization Toolbox and the Image Processing Toolbox and warns if either licence is missing.
- The YAML parser used for configuration files is bundled in ``third_party_codes/``.

Steps
~~~~~

1. Clone the repository, or download it and unzip it.
2. Edit the configuration files in ``yaml_config_files/``:

   - ``indenters_config.yaml``: properties of your indenters.
   - ``data_config.yaml``: default search path for your data.

3. Start MATLAB, ``cd`` into the repository folder, and run ``demo``.
4. When asked, answer ``yes`` to add the repository and its subfolders to the MATLAB search path.
5. Import your data (``.txt`` or ``.xls``) and follow the GUI workflow.

Only the loading part of each indentation test is imported. A file must have either 3 columns
(displacement, load, stiffness) or 6 columns (each value followed by its standard deviation).
The example files in ``data_indentation/`` show the accepted format. The complete step-by-step
workflow is described in ``Getting_started.txt``.

Python notebooks
----------------

The notebooks in ``notebooks/`` analyze the bundled examples in ``data_indentation/``. They run
independently of MATLAB.

For AFM-based area-function calibration, see the
`tip-shape calibration guide <docs/models.rst#afm-tip-shape-calibration>`_.

Setup
~~~~~

Install Python 3 with the packages used by the notebooks::

    pip install numpy scipy matplotlib pyyaml xlrd jupyter

From the repository root, start Jupyter and open a notebook from ``notebooks/``::

    jupyter lab

Each notebook finds the repository root automatically, so Jupyter can also be started from a subfolder.

Notebooks
~~~~~~~~~

.. list-table::
   :header-rows: 1

   * - Notebook
     - Example data
     - What it does
     - Extra requirement
   * - `multilayer_indentation.ipynb <notebooks/multilayer_indentation.ipynb>`_
     - Au/Ti/SiO2/Si (three films)
     - Mercier multilayer fit and hardness, checked against the saved NIMS output
     - None
   * - `multilayer_elastic_vs_plastic.ipynb <notebooks/multilayer_elastic_vs_plastic.ipynb>`_
     - Au/Ti/SiO2/Si (three films)
     - Compares the elastic multilayer fit with NIMS-style hardness estimates, and explains how these differ from a plastic constitutive simulation
     - None
   * - `single_film_elastic_vs_plastic.ipynb <notebooks/single_film_elastic_vs_plastic.ipynb>`_
     - SiO2/Si (one film), legacy ``.xls`` workbook
     - Bilayer Doerner–Nix fit and hardness, compared with the other bilayer models implemented in NIMS
     - ``xlrd``

FEM models
----------

See `the FEM documentation <docs/python_abaqus.rst>`_ for workflows, geometry and limitations.
None of the workflows submits or solves an analysis automatically.

- **Abaqus, from MATLAB:** run ``python4abaqus.m`` in ``matlab_code/fem/`` (or press the ``FEM`` button in the GUI) to generate a Python script for Abaqus/CAE. The legacy three-film script is ``data_indentation/MTS_3films_Au-Ti-SiO2-Si_CSM-1nm.py``.
- **Abaqus, Abapy input deck:** ``matlab_code/fem/abapy_export.py`` writes an Abaqus ``.inp`` file using Abapy, a Python library for generating Abaqus input. Abapy is not a solver. Run the script with the Python interpreter where Abapy is installed. The multilayer notebook can also write an Abapy script; this is off by default and does not need Abapy.
- **Ansys:** ``matlab_code/fem/discovery_indentation_geometry.py`` builds the geometry in Ansys Discovery/SpaceClaim, and ``mechanical_indentation_setup.py`` configures it in Ansys Mechanical (via ``workbench_indentation.wbjn``). These scripts use the Ansys scripting environment, not a standard Python interpreter.

Tests
-----

Run the Python tests from the repository root::

    python -m unittest discover -s tests -p "test_*.py"

The MATLAB test scripts are in ``tests/`` (``test_*.m``) and are run from MATLAB.

Documentation
-------------

To build the documentation locally, install ``docs/requirements.txt`` and run ``make html`` in ``docs/``
(or ``make.bat html`` on Windows).

Features
--------
The MATLAB GUI can:

- Plot and Analyze nanoindentation dataset with standard deviation ;

- Coefficient of the power law fit of the load-displacement curve ;

- Energy of the loading (area below the load-displacement curve) ;

- Plot of the Stiffness and the Load/Stiffness² evolution ;

- Young's modulus and Hardness of bulk materials ;

- Young's modulus and Hardness of a thin film on a substrate or on a multilayer sample (up to 3 layers on a substrate) ;

- Preparation of indentation FEM models for Abaqus and Ansys; see the
  `FEM documentation <docs/python_abaqus.rst>`_ for workflows and limitations.

Author
------
:Author: `David Mercier <david9684@gmail.com>`_ [1,2,3]

[1] `CEA, 17 Avenue des Martyrs, 38000 Grenoble, France <http://www.cea.fr/Pages/le-cea/les-centres-cea/grenoble.aspx>`_

[2] `Max-Planck-Institut für Eisenforschung, 40237 Düsseldorf, Germany <http://www.mpie.de/>`_

[3] `CRM Group, Avenue du Bois Saint-Jean 21, B27 – Quartier Polytech 4, 4000 Liège, Belgium <http://www.crmgroup.be/>`_

How to cite NIMS in your papers ?
------------------------------------

.. image::
  https://zenodo.org/badge/5888/DavidMercier/NIMS.svg
  :target: http://dx.doi.org/10.5281/zenodo.14610

Reference papers
------------------

* `Mercier D. et al., "Young's modulus measurement of a thin film from experimental nanoindentation performed on multilayer systems" (2010). <https://doi.org/10.1051/mattech/2011029>`_

* `Mercier D., "Behaviour laws of materials used in electrical contacts for « flip chip » technologies.", PhD thesis (2013) <https://tel.archives-ouvertes.fr/tel-01127940>`_

* `Mercier D., "Behaviour laws of materials used in electrical contacts for « flip chip » technologies." PhD defense (2013). <https://doi.org/10.5281/zenodo.11753>`_

* `Mercier D. et al., "Investigation of the fracture of very thin amorphous alumina film during spherical nanoindentation" (2017). <https://doi.org/10.1016/j.tsf.2017.07.040>`_

Acknowledgements
----------------
I acknowledge `Dr. V. Mandrillon <https://www.researchgate.net/profile/Vincent_Mandrillon>`_ from (`CEA <http://www.cea.fr/le-cea/les-centres-cea/grenoble>`_, France (Grenoble))
and to `Dr. M. Verdier <Marc.Verdier@simap.grenoble-inp.fr>`_ from (`SIMaP <http://simap.grenoble-inp.fr>`_, France (Grenoble)), for long discussions and many advices about nanoindentation.

I am grateful to `Dr. Igor Zlotnikov <https://www.researchgate.net/profile/Igor_Zlotnikov>`_ 
(`Max Planck Institute of Colloids and Interfaces <http://www.mpikg.mpg.de/>`_, Germany (Potsdam)), for providing Hysitron example files.

Keywords
--------
Matlab Toolbox ; Graphical User Interface ; Nanoindentation ; Young's modulus ; thin film ; multilayer system ; analytical model ; finite element modelling.

Screenshot
-------------

.. figure:: ./docs/_pictures/GUI_Main_Window_Esample_curve.png
   :scale: 40 %
   :align: center
   
   *Plot of the evolution of the Young's modulus of the sample in function of the indentation depth.*
