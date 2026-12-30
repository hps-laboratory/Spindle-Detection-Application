function spindle_auto = Label2Duration_Y(spindle_label_auto,params)
%LABEL2DURATION_Y 窓ごとの判定を，1エポック分のスピンドル区間（0/1の波形）に変換する
%   連続する陽性窓を1つのスピンドルとする（1窓だけでも検出する）．
%   学習ラベルは「窓のrate（75%）以上がスピンドル」なので，窓の連なりは実際の
%   スピンドルより長い．そのため両端を (1-rate)*win_len（0.125秒）ずつ除く．

    Fs = params.Fs;
    win_len   = round(params.win_len*Fs);
    slide_len = round(params.slide_len*Fs);
    trim      = round((1-params.rate)*params.win_len*Fs);

    spindle_auto = zeros(Fs*params.T,1);
    change = diff([0;spindle_label_auto(:)==1;0]);
    first  = find(change==1);
    last   = find(change==-1)-1;

    for j = 1:length(first)
        %FeatureExtractionの窓と同じ位置
        StartIndex = 1 + Fs + (first(j)-1)*slide_len + trim;
        EndIndex   = 1 + Fs + (last(j)-1)*slide_len + win_len - trim;
        spindle_auto(StartIndex:EndIndex,1) = 1;
    end
end
