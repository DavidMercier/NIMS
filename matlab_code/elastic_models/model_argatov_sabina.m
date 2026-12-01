function model_argatov_sabina(OPTIONS)
% Fit the Argatov and Sabina (2016) first-order elastic bilayer model.
gui = guidata(gcf);
substrateYoungModulus = gui.data.Es .* 1e-9; % GUI storage is Pa; fit moduli are GPa.
contactRadius = gui.results.ac;
thickness = gui.results.t_corr;
measured = gui.results.Esample_red;
if ~isnumeric(contactRadius) || ~isreal(contactRadius) || ...
        ~isvector(contactRadius) || isempty(contactRadius) || ...
        any(~isfinite(contactRadius(:)) | contactRadius(:) < 0) || ...
        ~isnumeric(thickness) || ~isreal(thickness) || ...
        isempty(thickness) || ...
        any(~isfinite(thickness(:)) | thickness(:) <= 0) || ...
        (~isscalar(thickness) && numel(thickness) ~= numel(contactRadius)) || ...
        ~isnumeric(measured) || ~isreal(measured) || ...
        ~isvector(measured) || numel(contactRadius) ~= numel(measured)
    error('NIMS:ArgatovSabina:InvalidData', ...
        'Matching contact-radius and modulus vectors, finite nonnegative radii, and positive film thicknesses are required.');
end

contactRadius = contactRadius(:);
measured = measured(:);
if ~isscalar(thickness)
    thickness = thickness(:);
end
contactRadiusRatio = contactRadius ./ thickness;
fitMask = isfinite(measured) & measured > 0;
fitX = contactRadiusRatio(fitMask);
fitMeasured = measured(fitMask);
if isempty(fitMeasured)
    error('NIMS:ArgatovSabina:InvalidData', ...
        'At least one finite, positive measured reduced modulus is required.');
end
if any(~fitMask)
    warning('NIMS:ArgatovSabina:InvalidSamples', ...
        'Excluded %d of %d samples with nonfinite or nonpositive reduced modulus from the fit.', ...
        sum(~fitMask), numel(fitMask));
end

minimum = gui.config.numerics.Min_YoungModulus;
maximum = gui.config.numerics.Max_YoungModulus;
initial = gui.data.Ef_red;
if ~isscalar(initial) || ~isfinite(initial) || initial <= 0 || ...
        ~isscalar(minimum) || ~isfinite(minimum) || minimum < 0 || ...
        ~isscalar(maximum) || ~isfinite(maximum) || maximum <= minimum
    error('NIMS:ArgatovSabina:InvalidFitBounds', ...
        'A positive initial film modulus and finite, increasing modulus bounds are required.');
end
minimumFit = max(minimum, eps(maximum));
if minimumFit >= maximum
    error('NIMS:ArgatovSabina:InvalidFitBounds', ...
        'The upper film-modulus bound must exceed the positive lower fit bound.');
end
% The asymptotic response can have a pole for soft-film trial moduli.
largestRatio = max(contactRadiusRatio);
domainLimit = 1 - sqrt(eps);
scaledAlpha = @(modulus) largestRatio .* argatov_sabina_alpha0( ...
    substrateYoungModulus ./ non_reduced_YM(modulus, gui.data.nuf), ...
    gui.data.nuf, gui.data.nus);
if scaledAlpha(maximum) >= domainLimit
    error('NIMS:ArgatovSabina:InvalidFitBounds', ...
        ['No admissible film modulus exists within the configured bounds for this contact-radius range. ', ...
        'Reduce the maximum depth, check the film thickness, or increase the upper modulus bound.']);
end
if scaledAlpha(minimumFit) >= domainLimit
    lower = minimumFit;
    upper = maximum;
    for iteration = 1:64
        midpoint = exp((log(lower) + log(upper)) ./ 2);
        if scaledAlpha(midpoint) >= domainLimit
            lower = midpoint;
        else
            upper = midpoint;
        end
        if upper - lower <= 1e-10 .* upper
            break;
        end
    end
    minimumFit = upper;
end
if initial < minimumFit
    initial = exp((log(minimumFit) + log(maximum)) ./ 2);
    warning('NIMS:ArgatovSabina:InitialGuessAdjusted', ...
        'Raised the initial reduced film modulus to %.6g GPa to stay in the positive-response domain.', initial);
end
initial = min(max(initial, minimumFit), maximum);
gui.results.A0 = initial;
model = @(filmReducedModulus, xdata) argatov_sabina_response( ...
    xdata, filmReducedModulus(1), substrateYoungModulus, gui.data.nuf, gui.data.nus);

if gui.config.licenceOpt_Flag
    [fit, gui.results.resnorm, gui.results.residual, ...
        gui.results.exitflag, gui.results.output, gui.results.lambda, ...
        gui.results.jacobian] = minimizationProcess(model, initial, ...
        fitX, fitMeasured, minimumFit, maximum, OPTIONS);
else
    options = optimset(OPTIONS, 'MaxFunEvals', 10000, 'MaxIter', 10000);
    [logFit, gui.results.resnorm, gui.results.exitflag, gui.results.output] = ...
        fminsearch(@objective, log(initial), options);
    fit = exp(logFit);
    warning('NIMS:ArgatovSabina:NoOptimizationToolbox', ...
        'Using fminsearch because Optimization Toolbox is unavailable.');
end

if ~isscalar(fit) || ~isfinite(fit) || fit <= 0
    error('NIMS:ArgatovSabina:InvalidFit', ...
        'The fitted reduced film modulus is not finite and positive.');
end
if gui.results.exitflag <= 0
    warning('NIMS:ArgatovSabina:FitDidNotConverge', ...
        'The Argatov-Sabina fit did not converge; inspect the results before use.');
end

fitted = model(fit, contactRadiusRatio);
gui.results.residual = fitted - measured;
gui.results.residual(~fitMask) = NaN;
gui.results.argatov_sabina_fit_mask = reshape(fitMask, ...
    size(gui.results.Esample_red));
gui.results.argatov_sabina_alpha0 = argatov_sabina_alpha0( ...
    substrateYoungModulus ./ non_reduced_YM(fit, gui.data.nuf), ...
    gui.data.nuf, gui.data.nus);
gui.results.Ef_red_sol_fit = fit;
gui.results.Em_red = reshape(fitted, size(gui.results.Esample_red));
gui.results.Ef_red = fit .* ones(size(gui.results.Esample_red));
guidata(gcf, gui);

    function sse = objective(logFilmReducedModulus)
        candidate = exp(logFilmReducedModulus(1));
        if ~isfinite(candidate) || candidate < minimumFit || candidate > maximum
            sse = Inf;
            return;
        end
        residual = model(candidate, fitX) - fitMeasured;
        sse = sum(residual .^ 2);
    end
end
