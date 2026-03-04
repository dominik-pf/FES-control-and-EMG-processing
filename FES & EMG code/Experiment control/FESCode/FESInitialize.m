% @TUM/ITR .10.2025
function FES=FESInitialize(FES,firsttime)

                global G

                anode=FES.Anode;
                cathodes   = zeros(16,1);
                amp        = zeros(16,1);
                width      = zeros(16,1);

                for j=1:length(FES.Cathod)
                    for ii=1:16
                        if ii==FES.Cathod(j)
                            cathodes(ii)=1;
                            amp(ii)=0.1;
                            width(ii)=300;
                        end
                    end
                end
                anodecommand=0;
                for m=1:length(anode)
                    anodecommand=anodecommand+2^(anode(m)-1);
                end

                str1=sprintf("*cathodes 1=%d,2=%d,3=%d,4=%d,5=%d,6=%d,7=%d,8=%d,9=%d,10=%d,11=%d,12=%d,13=%d,14=%d,15=%d,16=%d",cathodes);
                str2=sprintf("*amp 1=%0.1f,2=%0.1f,3=%0.1f,4=%0.1f,5=%0.1f,6=%0.1f,7=%0.1f,8=%0.1f,9=%0.1f,10=%0.1f,11=%0.1f,12=%0.1f,13=%0.1f,14=%0.1f,15=%0.1f,16=%0.1f",amp);
                str3=sprintf("*width 1=%d,2=%d,3=%d,4=%d,5=%d,6=%d,7=%d,8=%d,9=%d,10=%d,11=%d,12=%d,13=%d,14=%d,15=%d,16=%d",width);
                str4=sprintf("*anode %d",anodecommand);

                string=sprintf("velec %d *name %s %s, %s, %s, %s *selected 1 *sync 0",FES.ID, FES.name,str1,str2,str3,str4);

                %%

                str=sprintf("velec %d *name %s *pads ",FES.ID, FES.name);

                for i=1:16
                    for j=1:length(FES.Cathod)
                        if i==FES.Cathod(j)
                            str0=sprintf("%d=C,",i);
                            str=strcat(str,str0);
                        end
                    end
                    for j=1:length(FES.Anode)
                        if i==FES.Anode(j)
                            str0=sprintf("%d=A,",i);
                            str=strcat(str,str0);
                        end
                    end

                end


                str=strcat(str," *amp ");

                for i=1:16
                    for j=1:length(FES.Cathod)
                        if i==FES.Cathod(j)
                            str0=sprintf("%d=%%0.1f,",i);
                            str=strcat(str,str0);
                        end
                    end

                end

                str=strcat(str," *width ");

                for i=1:16
                    for j=1:length(FES.Cathod)
                        if i==FES.Cathod(j)
                            str0=sprintf("%d=%%d,",i);
                            str=strcat(str,str0);
                        end
                    end

                end

                str=strcat(str," *selected %d");

                FES.controlstr=str;
                FES.Ampdef = ones(length(FES.Cathod),1);
                FES.Widthdef= ones(length(FES.Cathod),1);

                if firsttime==1
                    fesconnection=0;
                    while ~fesconnection
                        try
                            G.deviceFES = serialport(G.deviceFES_com,115200);
                                                                                            % G.deviceFES = virtualFES(); 
                                                                                            % G.deviceFES.connect();
                            fesconnection=1;
                        catch
                            fprintf('Problem in FES connection, please wait ...\n');
                            %     return;
                            pause(5);
                            
                        end
                    end
                    configureTerminator(G.deviceFES,"CR/LF");

                    writeline(G.deviceFES,"iam DESKTOP")
                    readline(G.deviceFES);

                    writeline(G.deviceFES,"battery ? ")
                    readline(G.deviceFES)

                    writeline(G.deviceFES,strcat("freq ",sprintf("%d",FES.freq)));
                    readline(G.deviceFES);

                    G.FESOnFlg=0;
                    G.ActiveFES=0;

                end
                % [cmd,success] = gen_FES_command(G.Elec(no).Selectedanode,G.Elec(no).Selectedcathode,G.Elec(no).Amp,G.Elec(no).Width,G.Elec(no).Name,G.Elec(no).ID); %[electrode], [mA], [pulse width]
                % if success==1

                %     writeline(G.deviceFES,cmd);
                %     writeline(G.deviceFES, "velec 12 *name Elbow *cathodes 1=0,2=1,3=0,4=0,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *amp 1=0,2=0.2,3=0,4=0,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *width 1=0,2=300,3=0,4=0,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *anode 65280 *selected 1 *sync 0");
                %% define cathodn here it is 1 , 3, 4 and binary form of anod
                %%%%%%%%%%change%%%%%%%%%%%%%%%%

                % string=sprintf("velec 12 *name Elbow *cathodes 1=1,2=0,3=1,4=1,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *amp 1=0.1,2=0,3=0.1,4=0.1,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *width 1=300,2=0,3=300,4=300,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *anode 2 *selected 1 *sync 0");
                % writeline(G.deviceFES, "velec 12 *name Elbow *cathodes 1=1,2=0,3=1,4=1,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *amp 1=0.1,2=0,3=0.1,4=0.1,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *width 1=300,2=0,3=300,4=300,5=0,6=0,7=0,8=0,9=0,10=0,11=0,12=0,13=0,14=0,15=0,16=0, *anode 2 *selected 1 *sync 0");
                writeline(G.deviceFES, string);

                %%%%%%%%%%change%%%%%%%%%%%%%%%%
                readline(G.deviceFES);
                % end

                readline(G.deviceFES);

                % FESON(FES.name);

                % FESOFF();

            end

           