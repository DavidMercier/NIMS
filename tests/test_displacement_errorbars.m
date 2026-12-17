function tests = test_displacement_errorbars
tests = functiontests(localfunctions);
end

function setup(testCase)
fig = figure('Visible', 'off');
testCase.TestData.fig = fig;
gui.MainWindows = fig;
gui.handles.AxisPlot_GUI = axes('Parent', fig);
gui.handles.cb_log_plot_GUI = uicontrol(fig, 'Style', 'checkbox', 'Value', 0);
gui.handles.cb_lines_plot_GUI = uicontrol(fig, 'Style', 'checkbox', 'Value', 0);
gui.handles.cb_SD_plot_GUI = uicontrol(fig, 'Style', 'checkbox', 'Value', 1);
gui.handles.cb_SD_x_plot_GUI = uicontrol(fig, 'Style', 'checkbox', 'Value', 1);
gui.handles.cb_grid_plot_GUI = uicontrol(fig, 'Style', 'checkbox', 'Value', 0);
gui.handles.value_legend_location = uicontrol(fig, 'Style', 'popupmenu', ...
    'String', {'Best'}, 'Value', 1);
gui.handles.pb_residual_plot_GUI = uicontrol(fig, 'Style', 'pushbutton');
gui.handles.value_param2plotinxaxis_GUI = uicontrol(fig, 'Style', 'popupmenu', ...
    'String', {'Displacement'});
gui.handles.value_model_GUI = uicontrol(fig, 'Style', 'popupmenu', 'String', {'None'});
gui.handles.value_elastic_models_GUI = uicontrol(fig, 'Style', 'popupmenu', 'String', {'None'});
gui.handles.unitDisp_GUI = uicontrol(fig, 'Style', 'popupmenu', 'String', {'nm'});
gui.handles.unitLoad_GUI = uicontrol(fig, 'Style', 'popupmenu', 'String', {'mN'});
gui.handles.unitStif_GUI = uicontrol(fig, 'Style', 'popupmenu', 'String', {'N/m'});
gui.flag.flag_data = 1;
gui.data.t = 100;
gui.data.dispFact = 1;
gui.data.delta_h = [2, 4];
gui.variables.x_axis = 1;
gui.variables.y_axis = 1;
gui.variables.val2 = 1;
gui.variables.num_thinfilm = 1;
gui.axis.x2plot = [10, 20];
gui.axis.y2plot = [1, 3];
gui.axis.delta_y2plot = [0.1, 0.2];
gui.axis.xmin = 0;
gui.axis.xmax = 20;
gui.axis.ymax = 4;
gui.axis.xlabelstr = 'Displacement';
gui.axis.ylabelstr = 'Load';
gui.axis.title_str = 'Synthetic data';
gui.results = struct();
guidata(fig, gui);
end

function teardown(testCase)
delete(testCase.TestData.fig);
end

function testLoadingIndependentSDToggles(testCase)
figure(testCase.TestData.fig);
gui = guidata(gcf);
for show_x = 0:1
    for show_y = 0:1
        set(gui.handles.cb_SD_x_plot_GUI, 'Value', show_x);
        set(gui.handles.cb_SD_plot_GUI, 'Value', show_y);
        plot_exp_vs_mod;
        gui = guidata(gcf);
        verifyBars(testCase, gui.handles.plot_data, show_x, show_y, ...
            [2, 4], [0.1, 0.2]);
        if show_x
            verifyGreaterThanOrEqual(testCase, gui.handles.AxisPlot_GUI.XLim(2), 24);
        end
    end
end
end

function testDerivedAxisKeepsVerticalBars(testCase)
figure(testCase.TestData.fig);
gui = guidata(gcf);
gui.variables.x_axis = 2;
guidata(gcf, gui);
plot_exp_vs_mod;
gui = guidata(gcf);
verifyEqual(testCase, gui.handles.plot_data.YNegativeDelta, [0.1, 0.2]);
verifyTrue(testCase, isempty(gui.handles.plot_data.XNegativeDelta) || ...
    all(gui.handles.plot_data.XNegativeDelta == 0));
set(gui.handles.cb_SD_plot_GUI, 'Value', 0);
plot_exp_vs_mod;
gui = guidata(gcf);
verifyEqual(testCase, gui.handles.plot_data.Type, 'line');
end

function testLoadingWithModel(testCase)
figure(testCase.TestData.fig);
gui = guidata(gcf);
gui.variables.val2 = 2;
gui.axis.y2plot_2 = [1.1, 2.9];
gui.axis.legend2 = 'Model';
guidata(gcf, gui);
plot_exp_vs_mod;
gui = guidata(gcf);
verifyEqual(testCase, gui.handles.plot_data.XPositiveDelta, [2, 4]);
verifyEqual(testCase, gui.handles.plot_model.YData, [1.1, 2.9]);
end

function testUnloadingIndependentSDToggles(testCase)
figure(testCase.TestData.fig);
gui = guidata(gcf);
gui.data.unloading = struct('h', [20; 15], 'delta_h', [2; 1], ...
    'P', [3; 1], 'delta_P', [0.2; 0.1]);
guidata(gcf, gui);
set([gui.handles.cb_SD_x_plot_GUI, gui.handles.cb_SD_plot_GUI], 'Enable', 'off');
for show_x = 0:1
    for show_y = 0:1
        set(gui.handles.cb_SD_x_plot_GUI, 'Value', show_x);
        set(gui.handles.cb_SD_plot_GUI, 'Value', show_y);
        plot_unloading;
        gui = guidata(gcf);
        verifyEqual(testCase, get(gui.handles.cb_SD_x_plot_GUI, 'Enable'), 'on');
        verifyEqual(testCase, get(gui.handles.cb_SD_plot_GUI, 'Enable'), 'on');
        verifyBars(testCase, gui.handles.plot_data, show_x, show_y, ...
            [2; 1], [0.2; 0.1]);
    end
end
end

function verifyBars(testCase, plotted, show_x, show_y, expected_x, expected_y)
if ~show_x && ~show_y
    verifyEqual(testCase, plotted.Type, 'line');
    return;
end
if show_x
    verifyEqual(testCase, plotted.XNegativeDelta, expected_x);
    verifyEqual(testCase, plotted.XPositiveDelta, expected_x);
else
    verifyTrue(testCase, isempty(plotted.XNegativeDelta) || ...
        all(plotted.XNegativeDelta == 0));
end
if show_y
    verifyEqual(testCase, plotted.YNegativeDelta, expected_y);
    verifyEqual(testCase, plotted.YPositiveDelta, expected_y);
else
    verifyTrue(testCase, isempty(plotted.YNegativeDelta) || ...
        all(plotted.YNegativeDelta == 0));
end
end
