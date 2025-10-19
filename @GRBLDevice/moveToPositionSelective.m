function moveToPositionSelective(obj, varargin)
    % moveToPositionSelective - Move to position with selective axis control
    % Input:
    %   obj - GRBLDevice object
    %   varargin - Name-value pairs for coordinates and speed
    %     'X', value - X coordinate (optional)
    %     'Y', value - Y coordinate (optional)
    %     'Z', value - Z coordinate (optional)
    %     'Speed', value - Feed rate (optional, default 2000)
    %
    % Examples:
    %   obj.moveToPositionSelective('X', 10);           % Move only X to 10
    %   obj.moveToPositionSelective('Y', 5, 'Z', -2);   % Move Y to 5 and Z to -2
    %   obj.moveToPositionSelective('X', 0, 'Y', 0, 'Z', 0, 'Speed', 1000);

    % Parse input arguments
    p = inputParser;
    addParameter(p, 'X', [], @isnumeric);
    addParameter(p, 'Y', [], @isnumeric);
    addParameter(p, 'Z', [], @isnumeric);
    addParameter(p, 'Speed', 2000, @isnumeric);
    parse(p, varargin{:});

    % Build G-code command with only specified axes
    command = 'G1';

    if ~isempty(p.Results.X)
        command = [command sprintf(' X%.3f', p.Results.X)];
    end

    if ~isempty(p.Results.Y)
        command = [command sprintf(' Y%.3f', p.Results.Y)];
    end

    if ~isempty(p.Results.Z)
        command = [command sprintf(' Z%.3f', p.Results.Z)];
    end

    % Add feed rate
    command = [command sprintf(' F%.0f', p.Results.Speed)];

    % Send command to GRBL
    response = obj.queryGRBL(command, false);

    % Check if command was accepted
    if isempty(response) || ~contains(response, 'ok')
        error('Move command was not acknowledged by GRBL');
    end

end
