Getting started
================

.. include:: includes.rst

First, download the source code for the |matlab| toolbox.

`Source code is hosted on GitHub. <https://github.com/DavidMercier/NIMS>`_

For more details about using the toolbox, see:

.. code-block:: matlab

   Getting_started.txt
  
How to use the GUI for indentation data analysis?
####################################################

GUI stands for Graphical User Interface.

* Create or update your personal YAML configuration file in the
  `YAML folder <https://github.com/DavidMercier/nanoind-data-analysis/tree/master/yaml_config_files>`_

`See here how to create / modify your YAML file... 
<http://nims.readthedocs.org/en/latest/configuration.html>`_

* Run the following |matlab| script :

.. code-block:: matlab

   demo.m
   
* Answer 'y' or 'yes' (or press 'Enter') to add the toolbox to the |matlab| search path using this script:

.. code-block:: matlab

   path_management.m

* The following window opens:

.. figure:: ./_pictures/NIMS_Main_Window_Empty.png
   :width: 100%
   :align: center
   :alt: NIMS main window before indentation data are loaded, with configuration controls on the left and an empty plot.
   
   *NIMS main window before importing indentation data.*

* Import your (nano)indentation results by clicking the 'Select file' button.
  `Click here to have more details about valid format of data.
  <http://nims.readthedocs.org/en/latest/examples.html>`_
  The GUI window title identifies the specimen using the selected filename
  without its extension.

* A load-displacement curve is plotted (with a power law fit).
  The loading work is also given in the title of the plot.

* It is possible to plot the stiffness (raw data) without
  setting the GUI for Young's modulus calculation.

.. figure:: ./_pictures/GUI_File_Selector.png
   :scale: 40 %
   :align: center
   
   *File selector.*

.. figure:: ./_pictures/NIMS_Load_Displacement_Fit.png
   :name: load_displacement_fit
   :width: 100%
   :align: center
   :alt: Imported load-displacement measurements with a fitted model and loading work shown above the plot.
   
   *Example load-displacement data and model fit. The title reports the
   loading work and fit parameters for this dataset.*

* Choose and set (if needed) the indenter used to obtain (nano)indentation data.
* Select the lowest and the highest depth values (optional).
* Set the CSM correction (Berkovich indenter only; optional).
* Set the number of layers of your sample (0 = only bulk material, 1/2/3 = 1 to 3 thin layers on a substrate) (see :numref:`convention_multilayer`).

.. figure:: ./_pictures/convention_multilayer.png
   :name: convention_multilayer
   :scale: 40 %
   :align: center
   
   *Convention used to define a multilayer specimen.*

* Set the thickness, the Poisson's coefficient and the Young's modulus to each layer.
* Select the model to use for the contact displacement calculation and select the correction to apply.
* Select 'Red. Young's modulus(film+sub)' or 'Red. Young's modulus(film)' in order to plot
  the evolution of the reduced Young's modulus (raw calculation) of the sample vs. the evolution
  of the reduced Young's modulus (modeled) of the sample and/or of the thin film.
* Select the analytical bilayer or the multilayer model to use for the modelling of the reduced Young's modulus of the top thin film.
* Press the button 'SAVE' and a `YAML results file
  <https://github.com/DavidMercier/nanoind-data-analysis/blob/master/data_indentation/MTS_3films_Au-Ti-SiO2-Si_CSM-1nm.xls_Mercier%26al..yaml>`_
  and a `picture of the figure (.png format) <https://github.com/DavidMercier/nanoind-data-analysis/blob/master/data_indentation/MTS_3films_Au-Ti-SiO2-Si_CSM-1nm.xls_Mercier%26al..yaml.png>`_
  are created and stored in the `following folder <https://github.com/DavidMercier/nanoind-data-analysis/tree/master/data_indentation>`_.
* Press the button 'FEM' and generate a `Python script <https://github.com/DavidMercier/nanoind-data-analysis/blob/master/data_indentation/MTS_3films_Au-Ti-SiO2-Si_CSM-1nm.py>`_
  to model nanoindentation of multilayer sample based on parameters used in the GUI for ABAQUS.

.. figure:: ./_pictures/NIMS_Main_Window_Results.png
   :width: 100%
   :align: center
   :alt: Reduced Young's modulus of the sample versus indentation depth, with measurement error bars and a multilayer model curve.
   
   *Example sample-modulus view with a multilayer model overlay. The displayed
   film-modulus value and fit statistic belong to this example only; check fit
   quality and physical plausibility for your own data.*
   
.. figure:: ./_pictures/NIMS_Film_Modulus_Fit.png
   :width: 100%
   :align: center
   :alt: Reduced Young's modulus of the film versus indentation depth, with measurement error bars and a model curve.
   
   *Example film-modulus view. This particular screenshot reports R-squared
   = -2.3938, indicating a poor fit; it is not evidence that the model is
   suitable. Review residuals and revise inputs or model choice as needed.*
   
Links
#######

* `Guidata on Matlab website. <https://www.mathworks.com/help/matlab/ref/guidata.html>`_   
* `Matlab GUI. <http://www.mathworks.com/discovery/matlab-gui.html>`_
