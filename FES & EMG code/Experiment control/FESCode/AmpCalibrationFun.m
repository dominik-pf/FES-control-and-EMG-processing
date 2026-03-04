% @TUM/ITR .10.2025
function [amp,CalibrationEndFlg]=AmpCalibrationFun(Data,time)
            CalibrationEndFlg=0;
                if time<5
                    amp=Data.FESAmpMin;
                elseif time<10
                    amp=Data.FESAmpRangeVec(2);
                elseif time<15
                    amp=Data.FESAmpMin;
                elseif time<20
                    amp=Data.FESAmpRangeVec(3);
                elseif time<25
                    amp=Data.FESAmpMin;
                elseif time<30
                    amp=Data.FESAmpRangeVec(4);
                elseif time<35
                    amp=Data.FESAmpMin;
                elseif time<40
                    amp=Data.FESAmpRangeVec(5);
                elseif time<45
                    amp=Data.FESAmpMin;
                elseif time<50
                    amp=Data.FESAmpRangeVec(6);
                elseif time<55
                    amp=Data.FESAmpMin;
                elseif time<60
                    amp=Data.FESAmpRangeVec(7);
                elseif time<65
                    amp=Data.FESAmpMin;
                elseif time<70
                    amp=Data.FESAmpRangeVec(8);
                elseif time<75
                    amp=Data.FESAmpMin;
                elseif time<80
                    amp=Data.FESAmpRangeVec(9);
                elseif time<85
                    amp=Data.FESAmpMin;
                elseif time<90
                    amp=Data.FESAmpRangeVec(10);
                elseif time<95
                    amp=Data.FESAmpMin;
                elseif time<100
                    amp=Data.FESAmpRangeVec(11);
                elseif time<105
                    amp=Data.FESAmpMin;
                elseif time<110
                    amp=Data.FESAmpRangeVec(12);
                elseif time<115
                    amp=0;
                elseif time<120
                    amp=0;
                    CalibrationEndFlg=1;
                end

            end