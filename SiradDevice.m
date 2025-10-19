classdef SiradDevice < handle

    properties
        serialPort
        numOfSamples
        serialPortName
    end

    methods

        function obj = SiradDevice(serialPortName, numOfSamples)
            obj.serialPortName = serialPortName;
            obj.connectSiradDevice();
            obj.configureSiradDevice(numOfSamples);
        end

        function connectSiradDevice(obj)
            port = serialport(obj.serialPortName, 1000000, 'DataBits', 8, 'FlowControl', 'none', 'StopBits', 1, 'Parity', 'none', 'Timeout', 2);
            configureTerminator(port, 'CR/LF');
            flush(port);
            obj.serialPort = port;
            pause(0.1);
            disp('Sirad Device Conncected!');

        end

        function configureSiradDevice(obj, numOfSamples)
            % system and processing settings
            % ------------------------------------------------------------------------
            SYS_CONFIG = '!S11042B10'; % set to external trigger mode
            writeline(obj.serialPort, SYS_CONFIG);
            flush(obj.serialPort);

            % % BB_CONFIG = '!BA4520022'; % set to 1 ramp 频率点512
            % BB_CONFIG = '!BA4520032'; % set to 1 ramps 频率点2048
            % % BB_CONFIG = '!BA452002A'; % set to 1 ramps 频率点1024
            numOfSamplesMap = containers.Map({'512', '1024', '2048'}, {'!BA4520022', '!BA452002A', '!BA4520032'});
            BB_CONFIG = numOfSamplesMap(num2str(numOfSamples));

            writeline(obj.serialPort, BB_CONFIG);
            flush(obj.serialPort);
            obj.numOfSamples = 2048;
            % ------------------------------------------------------------------------

            % automatic frequency settings
            % ------------------------------------------------------------------------
            FSCAN = '!J'; % auto detect frequency
            writeline(obj.serialPort, FSCAN);
            flush(obj.serialPort);
            pause(1);

            MAXBW = '!K'; % set to max bandwidth
            writeline(obj.serialPort, MAXBW);
            flush(obj.serialPort);
            % ------------------------------------------------------------------------

            % manual frequency settings
            % ------------------------------------------------------------------------
            % RFE_CONFIG = '!F0201DA9C';  % 121.5 GHz, TRX_120_002
            % %RFE_CONFIG = '!F0201D4C0';  % 120 GHz, TRX_120_001
            % writeline(obj.serialPort, RFE_CONFIG);
            % flush(obj.serialPort);
            %
            % PLL_CONFIG = '!P00001388';  % bandwidth 5 GHz
            % writeline(obj.serialPort, PLL_CONFIG);
            % flush(obj.serialPort);
            % ------------------------------------------------------------------------
            pause(0.5);

        end

        function [dataI, dataQ] = triggerAndGetIQData(obj)
            dataI = [];
            dataQ = [];
            frameMI = '';
            frameMQ = '';

            max_attempts = 3;
            attempts = 0;

            while (isempty(frameMI) || isempty(frameMQ))
                frameMI = '';
                frameMQ = '';

                try
                    flush(obj.serialPort);
                    TRIGGER = '!M';
                    writeline(obj.serialPort, TRIGGER);
                    loop = 0;

                    while (loop < 5)
                        buf = readline(obj.serialPort);

                        if (~isempty(buf))
                            loop = loop + 1;

                            % Check for !MI and !MQ
                            if (contains(buf, "!MI"))
                                frameMI = buf;
                            end

                            if (contains(buf, "!MQ"))
                                frameMQ = buf;
                            end

                            % If we found both, break
                            if (~isempty(frameMI) && ~isempty(frameMQ))
                                break;
                            end

                        end

                    end

                    if (isempty(frameMI) || isempty(frameMQ))
                        error('Sirad Serial timeout');
                    end

                catch err
                    % serial timeout detected, reset port, resend config
                    disp("Sirad Serial timeout. Try to recover...");

                    delete(obj.serialPort);
                    pause(0.1);
                    obj.connectSiradDevice();
                    obj.configureSiradDevice();
                end

                attempts = attempts + 1;

                if (attempts >= max_attempts)
                    error('Sirad Serial timeout');
                end

            end

            % Process MI and MQ data
            dataI = obj.parseIQFrame(frameMI, "MI");
            dataQ = obj.parseIQFrame(frameMQ, "MQ");

        end

        function data = parseIQFrame(obj, buf, identifier)
            % frame format based on the provided image:
            % Start | Identifier  | Del | Cnt | Del | Size | Del | Sgn | Data | Del
            % !     | R/P/C/MI/MQ | /t  | n   | /t  | n    | /t  | -   | n    | /t

            frames = char(buf);
            position = strfind(frames, identifier);
            data = [];

            if (~isempty(position))
                % Extract data
                startPos = position(1);

                % The data appears to be tab-separated, find all tabs
                allTabs = find(frames == 9); % ASCII 9 is tab character

                % Find the first tab after identifier
                tabsAfter = allTabs(allTabs > startPos);

                if (~isempty(tabsAfter))
                    % Position after the first tab
                    dataStartPos = tabsAfter(1) + 1;

                    % Process all remaining data after identifier and its delimiters
                    dataStr = frames(dataStartPos:end);

                    % Split by tab character (ASCII 9)
                    dataParts = strsplit(dataStr, char(9));

                    if (~isempty(dataParts))
                        % Convert values to numbers, starting from 4th value
                        data = zeros(1, length(dataParts) - 3);

                        for i = 4:length(dataParts)

                            if ~isempty(dataParts{i})
                                data(i - 3) = str2double(dataParts{i});
                            end

                        end

                        % Remove NaN values
                        data = data(~isnan(data));
                    end

                end

            end

        end

    end

end
