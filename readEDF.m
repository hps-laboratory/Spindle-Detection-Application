function data = readEDF(filename, params)

arguments
    filename ;  % data file name 
    params struct;  % parameter structure
end

disp(filename)
data  = ConvertEDF(filename,'EEG');%読み込むEDFファイルによってチャンネル名のへんこうが必須

% EEG にローパスフィルタを掛ける
if abs(data.Fs - params.Fs) > 1e-6*params.Fs
    error('SpindleAPP:FsMismatch','The sampling rate is %g Hz in the EDF file but %g Hz in the settings. Correct the value in the Setting tab.',data.Fs,params.Fs);
end
valid = ~any(isnan(data.EEG),1); %存在しないチャンネル(NaN)は除く
data.EEG(:,valid)=lowpass(data.EEG(:,valid),60,params.Fs);

end  