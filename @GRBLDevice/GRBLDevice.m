classdef GRBLDevice < handle

    properties
        serialPort
        serialPortName
    end

    methods

        function obj = GRBLDevice(serialPortName)
            obj.serialPortName = serialPortName;
            obj.connectGRBLDevice();
            obj.configureGRBL();
        end

    end

end
