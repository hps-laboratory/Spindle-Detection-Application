function n = countWindows(params)
%COUNTWINDOWS 1エポックあたりの解析窓の数
%   FeatureExtractionの窓の進め方（先頭と末尾の1秒を除く）と一致させること
%   例: T=30 -> 110, T=20 -> 70 (win_len=0.5, slide_len=0.25)
    Fs = params.Fs;
    win_len   = round(params.win_len*Fs);
    slide_len = round(params.slide_len*Fs);
    n = max(floor(((params.T-1)*Fs - (1+Fs+win_len))/slide_len) + 1, 0);
end
