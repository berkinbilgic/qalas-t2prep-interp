%--------------------------------------------------------------------------
%% Prepare QALAS sequence blocks
%--------------------------------------------------------------------------

% Every dependency is vendored under ./3rd_party, so this folder is portable
% and runs from any checkout location without editing paths:
%   3rd_party/pulseq-master                 <- qalas_7T/pulseq-master
%   3rd_party/csv_MocoQalas/T2prep.txt      <- qalas_7T/4Turkey/csv_MocoQalas
%   3rd_party/ext_files_VSASL/*.txt         <- qalas_7T/ext_files_VSASL
%   3rd_party/LIBRARY/rmse.m                <- Matlab_Code_New/LIBRARY
% The generated 4.6 ms pulse is written to ./output rather than back into
% ext_files_VSASL as the internal script does, so derived files stay
% separate from the vendored inputs.

script_dir = fileparts(mfilename('fullpath'));

if isempty(script_dir)
    script_dir = pwd;   % running cell-by-cell: assume the current folder holds this script
end

dir_3rd_party = fullfile(script_dir, '3rd_party');

addpath(genpath(fullfile(dir_3rd_party, 'pulseq-master')));
addpath(fullfile(dir_3rd_party, 'LIBRARY'));   % rmse.m, shadows built-in

gMax = 28;
sMax = 150;
B0 = 2.89;

% Set system parameters
sys             =   mr.opts('MaxGrad', gMax, 'GradUnit', 'mT/m', ...
                            'MaxSlew', sMax, 'SlewUnit', 'T/m/s', ...
                            'rfRingdownTime', 20e-6, ...
                            'rfDeadTime', 100e-6, ...
                            'adcDeadTime', 10e-6, ...
                            'B0', B0);

path2use = [dir_3rd_party, filesep];

% Create sequence object and define FOV, resolution, and other high-level parameters
seq = mr.Sequence(sys);         % Create a new sequence object


% Prep pulses
% T2 prep and IR prep pulse are imported from external txt files
% txt file is in mag and phase, while mr.makeArbitraryRf assumes real and imag
t2prep = readmatrix([path2use, 'csv_MocoQalas/T2prep.txt']);
Re = t2prep(:,1) .* cos(t2prep(:,2));
Im = t2prep(:,1) .* sin(t2prep(:,2));

%t2prep_pulse = mr.makeArbitraryRf((Re+Im*1i).', 360*pi/180, 'system',sys, 'dwell', 1e-6);

FA_t2prep = 380.4;

t2prep_pulse = mr.makeArbitraryRf((Re+Im*1i).', FA_t2prep*pi/180, 'system',sys, 'dwell', 1e-6);
 

figure(1), subplot(211), plot(t2prep_pulse.t, abs(t2prep_pulse.signal)), axis tight, ylim([0,1200])
title('pulseq RF with FA scaling')
figure(1), subplot(212), plot(t2prep_pulse.t, angle(t2prep_pulse.signal)), axis tight

disp(1e3 * t2prep_pulse.shape_dur)

figure(11), subplot(211), plot(t2prep_pulse.t, abs(Re + 1i*Im)), axis tight, ylim([0,2])
title('text file RF normalized')
figure(11), subplot(212), plot(t2prep_pulse.t, angle(Re + 1i*Im)), axis tight

[max(abs(Re+1i*Im)), min(abs(Re+1i*Im))]


%--------------------------------------------------------------------------
%% load longer pulse from Borjan
%--------------------------------------------------------------------------

% default pulse
% pulse_name = 'versedHS_NormMagPhase_mu5_beta400.txt';

% longer pulse
pulse_name = 'versedHS_NormMagPhase_mu5_beta400_4834us.txt';

t2prep2 = readmatrix(fullfile(dir_3rd_party, 'ext_files_VSASL', pulse_name));

Re2 = t2prep2(:,1) .* cos(t2prep2(:,2));
Im2 = t2prep2(:,1) .* sin(t2prep2(:,2));

FA_t2prep = 380.4;

t2prep_pulse_4p8ms = mr.makeArbitraryRf((Re2+Im2*1i).', FA_t2prep*pi/180, 'system',sys, 'dwell', 1e-6);


figure(2), subplot(211), plot(t2prep_pulse_4p8ms.t, abs(t2prep_pulse_4p8ms.signal)), axis tight, ylim([0,750])
title('pulseq RF with FA scaling')
figure(2), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(t2prep_pulse_4p8ms.signal)), axis tight

figure(12), subplot(211), plot(t2prep_pulse_4p8ms.t, abs(Re2 + 1i*Im2)), axis tight, ylim([0,2])
title('text file RF normalized')
figure(12), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(Re2 + 1i*Im2)), axis tight

[max(abs(Re2+1i*Im2)), min(abs(Re2+1i*Im2))]

disp(1e3 * t2prep_pulse_4p8ms.shape_dur)


%--------------------------------------------------------------------------
%% interp the short pulse to the duration of the long one
%--------------------------------------------------------------------------

scale_factor1 = max(abs(t2prep_pulse.signal)) / max(abs(t2prep_pulse_4p8ms.signal));

ls = linspace(t2prep_pulse.t(1), t2prep_pulse.t(end), size(t2prep_pulse_4p8ms.signal,2));

res = interp1(t2prep_pulse.t, t2prep_pulse.signal, ls, 'spline') / scale_factor1;

figure(3), subplot(211), plot(t2prep_pulse_4p8ms.t, abs(res)), axis tight, ylim([0,750])
title('pulseq RF with FA scaling -> short interped to long')
figure(3), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(res)), axis tight, 


disp(['rmse: ', num2str(rmse(res, t2prep_pulse_4p8ms.signal)), '%'])


%--------------------------------------------------------------------------
%% interp the original pulse to 4.6 ms duration -> using 1 us raster
%--------------------------------------------------------------------------

pulse_duration = 4.6e-3;

num_points = pulse_duration * 1e6;

scale_factor_new = pulse_duration / t2prep_pulse.shape_dur;

ls_new = linspace(t2prep_pulse.t(1), t2prep_pulse.t(end), num_points);

new_pulse = interp1(t2prep_pulse.t, t2prep_pulse.signal, ls_new, 'spline') / scale_factor_new;

t_axis = [0:num_points-1] * 1e-6 + 5e-7;

figure(4), subplot(211), plot(t_axis, abs(new_pulse)), axis tight, ylim([0,750])
title('pulseq RF with FA scaling -> short interped to long 4.6 ms')
figure(4), subplot(212), plot(t_axis, angle(new_pulse)), axis tight, 


%--------------------------------------------------------------------------
%% write pulse as txt file
%--------------------------------------------------------------------------

new_pulse_norm = new_pulse / max(abs(new_pulse));

[max(abs(new_pulse_norm)), min(abs(new_pulse_norm))]

new_pulse_norm_abs = round(abs(new_pulse_norm) * 1e6)/1e6;
new_pulse_norm_phs = round(angle(new_pulse_norm) * 1e6)/1e6;

new_pulse_name = 'versedHS_NormMagPhase_mu5_beta400_4600us.txt';

writematrix([new_pulse_norm_abs(:), new_pulse_norm_phs(:)], ...,
    fullfile(script_dir, 'output', new_pulse_name), ...
    'Delimiter', 'tab')


%--------------------------------------------------------------------------
%% now load this file to make sure it works as intended 
%--------------------------------------------------------------------------

t2prep_test = readmatrix(fullfile(script_dir, 'output', new_pulse_name));

Re_test = t2prep_test(:,1) .* cos(t2prep_test(:,2));
Im_test = t2prep_test(:,1) .* sin(t2prep_test(:,2));

t2prep_pulse_test = mr.makeArbitraryRf((Re_test + Im_test*1i).', FA_t2prep*pi/180, 'system',sys, 'dwell', 1e-6);

figure(5), subplot(211), plot(t2prep_pulse_test.t, abs(t2prep_pulse_test.signal)), axis tight, ylim([0,750])
title('pulseq RF with FA scaling -> short interped to long 4.6 ms load from text')
figure(5), subplot(212), plot(t2prep_pulse_test.t, angle(t2prep_pulse_test.signal)), axis tight, 

% percent error
rmse(new_pulse, t2prep_pulse_test.signal)

figure(6), subplot(211), plot(t2prep_pulse_test.t, abs(t2prep_pulse_test.signal-new_pulse)), axis tight, ylim([0,750]/1000)
figure(6), subplot(212), plot(t2prep_pulse_test.t, angle(t2prep_pulse_test.signal .* conj(new_pulse))), axis tight, ylim([-pi,pi]/1000)


