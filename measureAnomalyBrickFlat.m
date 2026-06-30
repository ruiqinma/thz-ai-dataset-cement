% 水泥块平放扫描

function measureAnomalyBrickFlat()
    % ================================================
    % Anomaly Brick Detection Measurement (Flat Mode)
    % Materials: M1, M2, M3, M4 (Rectangular bricks)
    % Object laid flat, scanning on X-Y plane (Z fixed)
    % Z raises first, then X-Y move to start position
    % ================================================

    % Start timing
    overallStartTime = tic;
    fprintf('=== Anomaly Brick Measurement (Flat Mode) Started ===\n');
    fprintf('Start time: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf('==================\n\n');

    % ================================================
    % Configuration Parameters
    % ================================================

    % GRBL Device connection
    % grblDevice = GRBLDevice('/dev/cu.usbmodem11301');
    grblDevice = GRBLDevice('COM3');
    grblDevice.queryGRBL('G90'); % Absolute coordinate mode

    % VNA configuration
    % ['ms46131a', 'sirad'];
    vna = 'ms46131a';

    % Frequency band
    % ['4To40GHz', '112.8To134.9GHz', '219.5To269.5GHz'];
    band = '4To40GHz';

    % Materials: M1, M2, M3, M4 (Rectangular bricks)
    material = 'M1NoLens';

    % Center point coordinates
    centerX = 170; % X coordinate of scanning center (mm)
    centerY = 170; % Y coordinate of scanning center (mm)
    centerZ = 0; % Z fixed height above flat object (mm)

    % Scanning parameters
    points_of_width = 140; % Number of points in X direction
    points_of_height = 140; % Number of points in Y direction
    step = 5; % Scanning interval in mm

    % Calculate scanning rectangle based on center point and parameters
    totalRangeX = (points_of_width - 1) * step;
    xRangeStart = centerX - totalRangeX / 2;
    xRangeStop = centerX + totalRangeX / 2;

    totalRangeY = (points_of_height - 1) * step;
    yRangeStart = centerY - totalRangeY / 2;
    yRangeStop = centerY + totalRangeY / 2;

    % Measurement parameters
    frequencyPoints = 2048; % Fixed frequency points

    % Movement speeds (mm/min)
    xSpeed = 2000; % X-axis speed
    ySpeed = 2000; % Y-axis speed
    zSpeed = 500; % Z-axis speed

    % ================================================
    % Setup and Initialization
    % ================================================

    cleanupObj = onCleanup(@() returnToHome(grblDevice, xSpeed, ySpeed, zSpeed, centerZ));

    % Set up log file
    logFolder = 'log';

    if ~exist(logFolder, 'dir')
        mkdir(logFolder);
    end

    % Create log file name with scanning information
    timestamp = datestr(now, 'yyyymmdd_HHMMSS');
    logFileName = sprintf('%s_%s_%s_flat_scan%dx%d_%s.txt', ...
        vna, band, material, points_of_width, points_of_height, timestamp);
    logFilePath = fullfile(logFolder, logFileName);

    % Enable diary to save all console output to file
    diary(logFilePath);
    diary on;
    cleanupDiary = onCleanup(@() diary('off'));

    % Print scanning configuration
    fprintf('=== Scanning Configuration (Flat Mode) ===\n');
    fprintf('Material: %s\n', material);
    fprintf('Center point: X=%.1f mm, Y=%.1f mm, Z=%.1f mm (fixed height)\n', centerX, centerY, centerZ);
    fprintf('Scanning grid: %d x %d points\n', points_of_width, points_of_height);
    fprintf('Scanning interval: %d mm\n', step);
    fprintf('Z position: %.1f mm (fixed height above object)\n', centerZ);
    fprintf('X range: %.1f mm to %.1f mm (total: %.1f mm)\n', xRangeStart, xRangeStop, totalRangeX);
    fprintf('Y range: %.1f mm to %.1f mm (total: %.1f mm)\n', yRangeStart, yRangeStop, totalRangeY);
    fprintf('Frequency points: %d\n', frequencyPoints);
    fprintf('==============================\n\n');

    % Initialization phase timing
    initStartTime = tic;

    % Safety: raise Z first before moving X-Y
    fprintf('Raising Z to scanning height first (safety)...\n');
    fprintf('Moving to Z height: %.1f mm...\n', centerZ);
    grblDevice.moveToPositionSelective('Z', centerZ, 'Speed', zSpeed);
    grblDevice.waitForMotionComplete();

    % Then move X and Y to starting position
    fprintf('Moving to X center: %.1f mm...\n', centerX);
    grblDevice.moveToPositionSelective('X', centerX, 'Speed', xSpeed);
    grblDevice.waitForMotionComplete();

    fprintf('Moving to Y center: %.1f mm...\n', centerY);
    grblDevice.moveToPositionSelective('Y', centerY, 'Speed', ySpeed);
    grblDevice.waitForMotionComplete();

    initElapsed = toc(initStartTime);
    fprintf('Initialization completed, elapsed time: %s\n', formatTime(initElapsed));

    % ================================================
    % Start Measurement
    % ================================================

    fprintf('Starting measurement...\n');
    measurementStartTime = tic;

    % Initialize VNA device
    fprintf('Initializing VNA device with %d frequency points...\n', frequencyPoints);

    if vna == 'ms46131a'
        clear vnaDevice;
        % vnaDevice = VNADevice('TCPIP0::192.168.0.173::5001::SOCKET', frequencyPoints);
        vnaDevice = VNADevice('TCPIP0::127.0.0.1::5001::SOCKET', frequencyPoints);
        freqRawData = vnaDevice.Socket.SCPIquery(':SENS1:FREQ:DATA?');
        freqData = str2num(freqRawData);
        pause(5);
    else
        clear siradDevice;
        siradDevice = SiradDevice('/dev/cu.usbserial-130', frequencyPoints);
        pause(5);
    end

    % Initialize data storage arrays for the entire scanning grid
    fprintf('Initializing data storage for %dx%d grid with %d frequency points...\n', points_of_width, points_of_height, frequencyPoints);
    data_real = zeros(points_of_width, points_of_height, frequencyPoints);
    data_imag = zeros(points_of_width, points_of_height, frequencyPoints);

    % Store scanning parameters and metadata
    scanParams = struct();
    scanParams.material = material;
    scanParams.centerX = centerX;
    scanParams.centerY = centerY;
    scanParams.centerZ = centerZ;
    scanParams.points_of_width = points_of_width;
    scanParams.points_of_height = points_of_height;
    scanParams.step = step;
    scanParams.frequencyPoints = frequencyPoints;
    scanParams.vna = vna;
    scanParams.band = band;
    scanParams.timestamp = timestamp;
    scanParams.scanMode = 'flat_XY';

    % Perform serpentine scanning on X-Y plane (Z fixed)
    scanStartTime = tic;
    fprintf('Starting serpentine scanning on %dx%d grid (X-Y plane, Z fixed at %.1f mm)...\n', points_of_width, points_of_height, centerZ);

    for hIdx = 1:points_of_height
        fprintf('\nScanning row %d/%d...\n', hIdx, points_of_height);

        % Calculate current Y position (row direction)
        currentScanY = yRangeStop - (hIdx - 1) * step;

        % Determine scanning direction for serpentine pattern
        isOddRow = mod(hIdx, 2) == 1;

        if isOddRow
            xPositions = xRangeStop:-step:xRangeStart;
            fprintf('Left to right scanning\n');
        else
            xPositions = xRangeStart:step:xRangeStop;
            fprintf('Right to left scanning\n');
        end

        % Move to current Y position
        fprintf('Moving to Y position: %.1f mm\n', currentScanY);
        grblDevice.moveToPositionSelective('Y', currentScanY, 'Speed', ySpeed);
        grblDevice.waitForMotionComplete();

        % Scan along X direction
        for wIdx = 1:points_of_width
            currentScanX = xPositions(wIdx);
            scanPointStartTime = tic;

            fprintf('Point (%d,%d): X=%.1f mm, Y=%.1f mm, Z=%.1f mm (fixed) | ', wIdx, hIdx, currentScanX, currentScanY, centerZ);

            % Move to current X position
            grblDevice.moveToPositionSelective('X', currentScanX, 'Speed', xSpeed);
            grblDevice.waitForMotionComplete();

            % Collect measurement data
            if vna == 'ms46131a'
                vnaDevice.Socket.SCPIwrite(':TRIG:SING');
                vnaDevice.checkOpcDone();

                S11FData = vnaDevice.Socket.SCPIquery(':CALC1:PAR1:DATA:FDAT?');
                rawdata = str2num(S11FData);
                dataI = rawdata(:, 1);
                dataQ = rawdata(:, 2);
            else
                [dataI, dataQ] = siradDevice.triggerAndGetIQData();
            end

            % Store data in the correct grid position for serpentine pattern
            if isOddRow
                gridWIdx = wIdx;
            else
                gridWIdx = points_of_width - wIdx + 1;
            end

            data_real(gridWIdx, hIdx, :) = dataI;
            data_imag(gridWIdx, hIdx, :) = dataQ;

            scanPointElapsed = toc(scanPointStartTime);
            fprintf('Completed (elapsed time: %s)\n', formatTime(scanPointElapsed));
        end

    end

    scanElapsed = toc(scanStartTime);
    fprintf('Scanning completed, elapsed time: %s\n', formatTime(scanElapsed));

    % Save data to MAT file
    fprintf('Saving data to MAT file...\n');
    dataFolder = 'data';

    if ~exist(dataFolder, 'dir')
        mkdir(dataFolder);
    end

    matFileName = sprintf('%s_%s_%s_flat_%dx%d_%dpts_%s.mat', ...
        vna, band, material, points_of_width, points_of_height, frequencyPoints, timestamp);
    matFilePath = fullfile(dataFolder, matFileName);

    % Check if file already exists
    if exist(matFilePath, 'file')
        error('MAT file already exists, program exits to prevent data overwrite: %s\nPlease check and modify related variables or delete existing files before running again', matFilePath);
    end

    % Save all data and parameters
    save(matFilePath, 'data_real', 'data_imag', 'freqData', 'scanParams', '-v7.3');
    fprintf('Data saved to: %s\n', matFilePath);

    measurementElapsed = toc(measurementStartTime);
    overallElapsed = toc(overallStartTime);

    fprintf('\n=== Anomaly Brick Measurement (Flat Mode) Completed ===\n');
    fprintf('Scanning grid: %dx%d points with %d frequency points\n', points_of_width, points_of_height, frequencyPoints);
    fprintf('Measurement phase elapsed time: %s\n', formatTime(measurementElapsed));
    fprintf('Total elapsed time: %s\n', formatTime(overallElapsed));
    fprintf('End time: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf('==================\n');
end

function timeStr = formatTime(seconds)
    hours = floor(seconds / 3600);
    minutes = floor(mod(seconds, 3600) / 60);
    secs = mod(seconds, 60);

    if hours > 0
        timeStr = sprintf('%d:%02d:%02.1f', hours, minutes, secs);
    else
        timeStr = sprintf('%02d:%02.1f', minutes, secs);
    end

end

function returnToHome(grblDevice, xSpeed, ySpeed, zSpeed, safeZ)
    fprintf('\nProgram ended, preparing to return to home position...\n');

    % Safety: keep Z at scanning height while moving X-Y back
    fprintf('Ensuring Z is at safe height (%.1f mm) before moving X-Y...\n', safeZ);
    grblDevice.moveToPositionSelective('Z', safeZ, 'Speed', zSpeed);
    grblDevice.waitForMotionComplete();

    % Move X and Y to home first (while Z is still high)
    fprintf('Returning X to home...\n');
    grblDevice.moveToPositionSelective('X', 0, 'Speed', xSpeed);
    grblDevice.waitForMotionComplete();

    fprintf('Returning Y to home...\n');
    grblDevice.moveToPositionSelective('Y', 0, 'Speed', ySpeed);
    grblDevice.waitForMotionComplete();

    % Finally lower Z to home
    fprintf('Lowering Z to home...\n');
    grblDevice.moveToPositionSelective('Z', 0, 'Speed', zSpeed);
    grblDevice.waitForMotionComplete();

    fprintf('All axes returned to home position.\n');

end
