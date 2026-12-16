%% Copyright 2026 MERCIER David
function import_tip_shape_GUI
%% Import a Gwyddion ASCII height map and update the active indenter area function
fig = gcf;
gui = guidata(fig);

[filename, pathname] = uigetfile( ...
    {'*.txt', 'Gwyddion ASCII height matrix (*.txt)'}, ...
    'Select leveled Gwyddion ASCII height map', gui.config.data.data_path);
if isequal(filename, 0)
    return
end
inputFile = fullfile(pathname, filename);

prompts = { ...
    'Scan size X (um):', ...
    'Scan size Y (um):', ...
    'Height unit (m, um, or nm):', ...
    'Height bin size (nm):', ...
    'Maximum fit depth (nm, blank for all valid bins):', ...
    'Number of NIMS fit terms (1-9):'};
defaults = {'', '', 'm', '10', '', '3'};
answers = inputdlg(prompts, 'AFM tip-shape calibration', 1, defaults);
if isempty(answers)
    return
end

scanSizeX = str2double(answers{1});
scanSizeY = str2double(answers{2});
heightUnit = lower(strtrim(answers{3}));
binSize = str2double(answers{4});
fitDepthText = strtrim(answers{5});
fitTerms = str2double(answers{6});
if ~isfinite(scanSizeX) || scanSizeX <= 0 || ...
        ~isfinite(scanSizeY) || scanSizeY <= 0
    errordlg('Both scan sizes must be finite, positive values in micrometers.', ...
        'Invalid scan size');
    return
end
if ~any(strcmp(heightUnit, {'m', 'um', 'nm'}))
    errordlg('Height unit must be m, um, or nm.', 'Invalid height unit');
    return
end
if ~isfinite(binSize) || binSize <= 0
    errordlg('Height bin size must be a finite, positive value in nm.', ...
        'Invalid bin size');
    return
end
if ~isfinite(fitTerms) || fitTerms < 1 || fitTerms > 9 || fitTerms ~= fix(fitTerms)
    errordlg('Number of fit terms must be an integer from 1 to 9.', ...
        'Invalid fit terms');
    return
end
fitDepth = [];
if ~isempty(fitDepthText)
    fitDepth = str2double(fitDepthText);
    if ~isfinite(fitDepth) || fitDepth <= 0
        errordlg('Maximum fit depth must be a finite, positive value in nm.', ...
            'Invalid fit depth');
        return
    end
end

[pathname, name] = fileparts(inputFile);
profileFile = fullfile(pathname, [name '-area-function.csv']);
if exist(profileFile, 'file')
    answer = questdlg( ...
        sprintf('Overwrite the existing profile file?\n%s', profileFile), ...
        'Confirm overwrite', 'Yes', 'No', 'No');
    if ~strcmp(answer, 'Yes')
        return
    end
end

nimsRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
pythonScript = fullfile(nimsRoot, 'python', 'tip_shape.py');
if ~exist(pythonScript, 'file')
    errordlg(sprintf('NIMS tip-shape utility was not found:\n%s', pythonScript), ...
        'Missing Python utility');
    return
end
pythonExecutable = getenv('NIMS_PYTHON_EXECUTABLE');
if isempty(pythonExecutable)
    pythonExecutable = 'python';
end
coefficientFile = [tempname '.csv'];
deleteTemporaryFile = onCleanup(@() remove_if_present(coefficientFile));

try
    command = sprintf('%s %s %s --scan-size-x-um %.17g --scan-size-y-um %.17g --z-unit %s --bin-size-nm %.17g --terms %d --output %s --coefficients-output %s', ...
        shellquote(pythonExecutable), shellquote(pythonScript), shellquote(inputFile), ...
        scanSizeX, scanSizeY, heightUnit, binSize, fitTerms, ...
        shellquote(profileFile), shellquote(coefficientFile));
catch exception
    errordlg(exception.message, 'Invalid path');
    return
end
if ~isempty(fitDepth)
    command = [command sprintf(' --fit-max-depth-nm %.17g', fitDepth)];
end
[status, output] = system([command ' 2>&1']);
if status ~= 0
    errordlg(sprintf('Tip-shape calibration failed (status %d):\n%s', ...
        status, output), 'Calibration failed');
    return
end

try
    coefficients = dlmread(coefficientFile, ',');
catch exception
    errordlg(sprintf('Could not read the fitted NIMS coefficients:\n%s', ...
        exception.message), 'Calibration output error');
    return
end
coefficients = coefficients(:)';
if numel(coefficients) ~= 9 || any(~isfinite(coefficients))
    errordlg('The Python utility did not return nine finite NIMS coefficients.', ...
        'Calibration output error');
    return
end

indenterList = get(gui.handles.value_indentertype_GUI, 'String');
indenterIndex = get(gui.handles.value_indentertype_GUI, 'Value');
if iscell(indenterList)
    indenterId = indenterList{indenterIndex};
else
    indenterId = strtrim(indenterList(indenterIndex, :));
end
if ~isfield(gui.config.indenter, indenterId)
    errordlg(sprintf('No YAML indenter entry exists for %s.', indenterId), ...
        'Missing indenter configuration');
    return
end
areaConfiguration = gui.config.indenter.(indenterId);
if iscell(areaConfiguration)
    areaConfiguration = cell2mat(areaConfiguration(:))';
else
    areaConfiguration = areaConfiguration(:)';
end
if numel(areaConfiguration) ~= 11
    errordlg(sprintf('The YAML entry for %s must contain C0-C8, tip defect, and semi-angle.', ...
        indenterId), 'Invalid indenter configuration');
    return
end

areaConfiguration(1:9) = coefficients;
gui.config.indenter.(indenterId) = num2cell(areaConfiguration);
controlNames = { ...
    'value_C0_GUI', 'value_C1_GUI', 'value_C2_GUI', ...
    'value_C3_GUI', 'value_C4_GUI'};
for index = 1:numel(controlNames)
    set(gui.handles.(controlNames{index}), ...
        'String', sprintf('%.10g', coefficients(index)));
end
guidata(fig, gui);

figure(fig);
if isfield(gui, 'flag') && isfield(gui.flag, 'flag_data') && gui.flag.flag_data
    get_and_plot;
end

coefficientText = sprintf('%.10g, ', coefficients(1:end-1));
coefficientText = [coefficientText sprintf('%.10g', coefficients(end))];
message = sprintf([ ...
    'Updated C0-C8 for %s in this NIMS session.\n\n' ...
    'Coefficients: [%s]\n\n%s\n' ...
    'Tip defect and semi-angle were retained. To persist the coefficients, ' ...
    'edit the matching indenters_config.yaml entry.'], ...
    indenterId, coefficientText, output);
msgbox(message, 'AFM tip calibration complete');
clear deleteTemporaryFile

end

function quoted = shellquote(value)
if ~ischar(value) || isempty(value)
    error('NIMS:TipShape:Path', 'Paths must be nonempty character vectors.');
end
if ispc
    if any(ismember(value, ['"%' char(33) char(10) char(13)]))
        error('NIMS:TipShape:Path', ...
            'Path contains characters unsupported by the Windows command shell.');
    end
    quoted = ['"' value '"'];
else
    quoted = ['''' strrep(value, '''', '''"''"''') ''''];
end
end

function remove_if_present(path)
if exist(path, 'file')
    delete(path);
end
end
