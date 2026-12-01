function tests = test_argatov_sabina
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
repoRoot = fileparts(fileparts(mfilename('fullpath')));
paths = {fullfile(repoRoot, 'matlab_code'), ...
    fullfile(repoRoot, 'matlab_code', 'elastic_models')};
existing = strsplit(path, pathsep);
testCase.TestData.addedPaths = paths(~ismember(paths, existing));
for ii = 1:numel(testCase.TestData.addedPaths)
    addpath(testCase.TestData.addedPaths{ii});
end
end

function teardownOnce(testCase)
for ii = 1:numel(testCase.TestData.addedPaths)
    rmpath(testCase.TestData.addedPaths{ii});
end
end

function testAlpha0ReferenceValueAndEqualMaterials(testCase)
verifyEqual(testCase, argatov_sabina_alpha0(1, 0.3, 0.3), 0, ...
    'AbsTol', 1e-10);
verifyEqual(testCase, argatov_sabina_alpha0(0.5, 0.3, 0.3), ...
    -0.7127662438, 'AbsTol', 1e-8);
end

function testReducedModulusResponse(testCase)
filmReducedModulus = 120 / (1 - 0.3 ^ 2);
ratio = [0, 0.1, 0.2];
alpha0 = argatov_sabina_alpha0(70 / 120, 0.3, 0.3);
actual = argatov_sabina_response(ratio, filmReducedModulus, 70, 0.3, 0.3);
expected = filmReducedModulus ./ (1 - alpha0 .* ratio);
verifyEqual(testCase, actual, expected, 'AbsTol', 1e-10);
verifyEqual(testCase, actual(1), filmReducedModulus, 'AbsTol', 1e-10);
verifyError(testCase, @() argatov_sabina_response(-1, ...
    filmReducedModulus, 70, 0.3, 0.3), 'NIMS:ArgatovSabina:InvalidInput');
end

function testFitSyntheticCurve(testCase)
fig = figure('Visible', 'off');
cleanup = onCleanup(@() close(fig));
filmReducedModulus = 120 / (1 - 0.3 ^ 2);
ratio = linspace(0.01, 0.3, 30)';
gui.data.Es = 70e9;
gui.data.nuf = 0.3;
gui.data.nus = 0.25;
gui.data.Ef_red = 80;
gui.results.ac = ratio;
gui.results.t_corr = 1;
gui.results.Esample_red = argatov_sabina_response( ...
    ratio, filmReducedModulus, 70, gui.data.nuf, gui.data.nus);
gui.config.numerics.Min_YoungModulus = 1;
gui.config.numerics.Max_YoungModulus = 1000;
gui.config.licenceOpt_Flag = false;
guidata(fig, gui);
options = optimset('Display', 'off', 'TolX', 1e-10, 'TolFun', 1e-12);

warningState = warning('on', 'NIMS:ArgatovSabina:NoOptimizationToolbox');
restoreWarning = onCleanup(@() warning(warningState));
verifyWarning(testCase, @() model_argatov_sabina(options), ...
    'NIMS:ArgatovSabina:NoOptimizationToolbox');
result = guidata(fig);
verifyGreaterThan(testCase, result.results.exitflag, 0);
verifyEqual(testCase, result.results.Ef_red_sol_fit, ...
    filmReducedModulus, 'RelTol', 1e-6);
verifyEqual(testCase, result.results.Em_red, ...
    gui.results.Esample_red, 'AbsTol', 1e-6);
verifyEqual(testCase, result.results.argatov_sabina_fit_mask, ...
    true(size(gui.results.Esample_red)));
verifyEqual(testCase, result.results.argatov_sabina_alpha0, ...
    argatov_sabina_alpha0(70 / 120, gui.data.nuf, gui.data.nus), 'AbsTol', 1e-6);
clear restoreWarning cleanup;
end

function testFitWithInitialGuessBeyondResponsePole(testCase)
for useToolbox = [false, true]
    if useToolbox && ~license('test', 'Optimization_Toolbox')
        continue;
    end
    fig = figure('Visible', 'off');
    cleanup = onCleanup(@() close(fig));
    expected = 120 / (1 - 0.3 ^ 2);
    gui.data.Es = 70e9;
    gui.data.nuf = 0.3;
    gui.data.nus = 0.3;
    gui.data.Ef_red = 1;
    gui.results.ac = linspace(0.01, 2, 30)';
    gui.results.t_corr = ones(1, 30);
    gui.results.Esample_red = argatov_sabina_response( ...
        gui.results.ac, expected, 70, 0.3, 0.3)';
    gui.config.numerics.Min_YoungModulus = 0;
    gui.config.numerics.Max_YoungModulus = 1000;
    gui.config.licenceOpt_Flag = useToolbox;
    guidata(fig, gui);
    verifyError(testCase, @() argatov_sabina_response( ...
        gui.results.ac, gui.data.Ef_red, 70, 0.3, 0.3), ...
        'NIMS:ArgatovSabina:InvalidResponse');
    options = optimset('Display', 'off', 'TolX', 1e-10, 'TolFun', 1e-12);
    warningState = warning('off', 'NIMS:ArgatovSabina:NoOptimizationToolbox');
    restoreWarning = onCleanup(@() warning(warningState));
    verifyWarning(testCase, @() model_argatov_sabina(options), ...
        'NIMS:ArgatovSabina:InitialGuessAdjusted');
    result = guidata(fig);
    verifyGreaterThan(testCase, result.results.exitflag, 0);
    verifyEqual(testCase, result.results.Ef_red_sol_fit, expected, 'RelTol', 1e-6);
    verifyEqual(testCase, result.results.Em_red, gui.results.Esample_red, 'AbsTol', 1e-6);
    clear restoreWarning cleanup;
end
end

function testRejectsBoundsOutsidePositiveResponseDomain(testCase)
fig = figure('Visible', 'off');
cleanup = onCleanup(@() close(fig));
gui.data.Es = 70e9;
gui.data.nuf = 0.3;
gui.data.nus = 0.3;
gui.data.Ef_red = 1;
gui.results.ac = [0.01; 2];
gui.results.t_corr = 1;
gui.results.Esample_red = [100; 80];
gui.config.numerics.Min_YoungModulus = 0;
gui.config.numerics.Max_YoungModulus = 2;
gui.config.licenceOpt_Flag = false;
guidata(fig, gui);
verifyError(testCase, @() model_argatov_sabina(optimset('Display', 'off')), ...
    'NIMS:ArgatovSabina:InvalidFitBounds');
end
