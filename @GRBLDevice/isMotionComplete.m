function isComplete = isMotionComplete(obj)
    % isMotionComplete - Check if current motion is complete
    % Input:
    %   serialPort - Serial port object
    % Output:
    %   isComplete - Boolean indicating if motion is complete

    % Query current status
    response = obj.queryGRBL('?', false);

    % If no response, assume motion is not complete
    if isempty(response)
        isComplete = false;
        return;
    end

    % Find status information (within <> brackets)
    statusMatch = regexp(response, '<[^>]+>', 'match');

    if isempty(statusMatch)
        isComplete = false;
        return;
    end

    % Get the last status
    lastStatus = statusMatch{end};

    % Check if status is Idle
    % Status can be: Idle, Run, Hold, Door, Home, Alarm, Check
    isComplete = contains(lastStatus, 'Idle');
end
