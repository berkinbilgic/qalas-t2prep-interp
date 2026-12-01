%--------------------------------------------------------------------------
%% Prepare QALAS sequence blocks
%--------------------------------------------------------------------------

% Every dependency is vendored under ./3rd_party, so this folder is portable
% and runs from any checkout location without editing paths:
%   3rd_party/pulseq-master                 <- qalas_7T/pulseq-master
%   3rd_party/csv_MocoQalas/T2prep.txt      <- qalas_7T/4Turkey/csv_MocoQalas
%   3rd_party/ext_files_VSASL/*.txt         <- qalas_7T/ext_files_VSASL
%   3rd_party/LIBRARY/rmse.m                <- Matlab_Code_New/LIBRARY
% The vendored subfolder names match the MGH cluster source tree they came
% from, so the relative file paths used below are unchanged from the internal
% script this was derived from.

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
figure(1), subplot(212), plot(t2prep_pulse.t, angle(t2prep_pulse.signal)), axis tight

disp(1e3 * t2prep_pulse.shape_dur)

figure(11), subplot(211), plot(t2prep_pulse.t, abs(Re + 1i*Im)), axis tight, ylim([0,2])
figure(11), subplot(212), plot(t2prep_pulse.t, angle(Re + 1i*Im)), axis tight

[max(abs(Re+1i*Im)), min(abs(Re+1i*Im))]


%--------------------------------------------------------------------------
%% longer pulse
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
figure(2), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(t2prep_pulse_4p8ms.signal)), axis tight

figure(12), subplot(211), plot(t2prep_pulse_4p8ms.t, abs(Re2 + 1i*Im2)), axis tight, ylim([0,2])
figure(12), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(Re2 + 1i*Im2)), axis tight

[max(abs(Re2+1i*Im2)), min(abs(Re2+1i*Im2))]

disp(1e3 * t2prep_pulse_4p8ms.shape_dur)


%--------------------------------------------------------------------------
%% try to interp the short pulse to the duration of the long one
%--------------------------------------------------------------------------

scale_factor1 = max(abs(t2prep_pulse.signal)) / max(abs(t2prep_pulse_4p8ms.signal));
scale_factor2 = t2prep_pulse_4p8ms.shape_dur / t2prep_pulse.shape_dur;

ls = linspace(t2prep_pulse.t(1), t2prep_pulse.t(end), size(t2prep_pulse_4p8ms.signal,2));

res = interp1(t2prep_pulse.t, t2prep_pulse.signal, ls, 'spline') / scale_factor1;

figure(3), subplot(211), plot(t2prep_pulse_4p8ms.t, abs(res)), axis tight, ylim([0,750])
figure(3), subplot(212), plot(t2prep_pulse_4p8ms.t, angle(res)), axis tight, 


disp(['rmse: ', num2str(rmse(res, t2prep_pulse_4p8ms.signal)), '%'])

