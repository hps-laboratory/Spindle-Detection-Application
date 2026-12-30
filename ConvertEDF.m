function PSGdata = ConvertEDF(filename,datatype) 
%-------------------------------------------------- 
% EDFファイルをmat形式に変換してstructデータに変換するための関数
% 
% 
%-------------------------------------------------- 
if nargin < 2; datatype = 'EEG_notnecessary';end

    [hdr,sighdr,data] = blockEdfLoad(filename);

if strcmp('EEG',datatype)
    %%読み込むEDFファイルのチャンネルを指定
    labels = {sighdr.signal_labels};
    C3_index = find(strcmp(labels,'EEG C3-A2'),1);
    if isempty(C3_index)
        error('SpindleAPP:noC3','The EDF file has no channel "EEG C3-A2". Channels found: %s',strjoin(labels,', '));
    end
    C3 = data{1,C3_index};
    N  = length(C3);

    %検出に使うのはC3のみ．他のチャンネルは，無い場合や長さが違う場合はNaNで埋める
    C4 = pickChannel(data,strcmp(labels,'EEG C4-A1'),N);
    O1 = pickChannel(data,strcmp(labels,'EEG O1-A2'),N);
    O2 = pickChannel(data,strcmp(labels,'EEG O2-A1'),N);
    EEG = horzcat(C3,C4,O1,O2);

    EMGchin = pickChannel(data,strcmp(labels,'EMG Chin'),[]);
    ECG  = pickChannel(data,contains(labels,'ECG'),[]);
    LEOG = pickChannel(data,contains(labels,'EOG Left'),[]);
    REOG = pickChannel(data,contains(labels,'EOG Right'),[]);
    if numel(LEOG) ~= numel(REOG)
        LEOG = NaN; REOG = NaN;
    end
    EOG = horzcat(LEOG,REOG);
else
    C3_index = 1;
    C3 = data{1,1};
    C4 = data{1,2};
    O1 = data{1,3};
    O2 = data{1,4};
    EEG = horzcat(C3,C4,O1,O2);
    LEOG = data{1,5};
    REOG = data{1,6};
    EOG = horzcat(LEOG,REOG);
    
    EMGchin = data{1,7};
    ECG = data{1,8};
end
    Fs = sighdr(C3_index).samples_in_record/hdr.data_record_duration; %C3の実際のサンプリング周波数
    PSGdata = struct('EEG',EEG,'EOG',EOG,'EMGchin',EMGchin,'ECG',ECG,'Fs',Fs);
end

function x = pickChannel(data,mask,N)
%maskに最後に一致するチャンネルを返す．Nを指定した場合，長さがNでなければNaN(N,1)
    k = find(mask,1,'last');
    if isempty(k)
        x = NaN(max([N,1]),1);
    else
        x = data{1,k};
        if ~isempty(N) && length(x) ~= N
            x = NaN(N,1);
        end
    end
end