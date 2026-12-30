function label = predictWindows(Models,Data)
%PREDICTWINDOWS 各窓がスピンドルかどうかを判定する（1:スピンドル，0:それ以外）
%   陽性クラスのスコアの割合が Models.Threshold を超えた窓を陽性とする．
%   Thresholdを持たない旧版のモデルでは0.5とする．
    threshold = 0.5;
    if isfield(Models,'Threshold')
        threshold = Models.Threshold;
    end
    [~,score] = predict(Models.RUSB_model,Data);
    positive = Models.RUSB_model.ClassNames == 1;
    label = double(score(:,positive)./sum(score,2) > threshold);
end
