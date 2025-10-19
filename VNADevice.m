classdef VNADevice < handle

    properties
        Socket
        ResourceName
        FrequencyData
    end

    methods

        function obj = VNADevice(resource_name, numOfPoints)
            obj.ResourceName = resource_name;
            fprintf('Connecting VNA...\n');
            obj.Socket = InstrumentSocketConnection(obj.ResourceName, 10);
            obj.Socket.connect;
            fprintf('VNA connected successfully\n');

            % Configure VNA
            obj.configureVNA(numOfPoints);
        end

        function configureVNA(obj, numOfPoints)
            fprintf('Configuring VNA...\n');
            % :MMEM:LOAD & :MMEM:STOR
            % Automatically load VNA parameters through configuration file
            SetupFileMap = containers.Map({'512', '1024', '2048'}, {'20250328_diret-connect_512-samples_4-40GHz.chx', '20250328_diret-connect_1024-samples_4-40GHz.chx', '20250328_diret-connect_2048-samples_4-40GHz.chx'});
            numOfPointsStr = num2str(numOfPoints);
            SetupFile = SetupFileMap(numOfPointsStr);
            obj.Socket.SCPIwrite([':MMEM:LOAD ''C:\Users\paper\Desktop\ms46131a-calibration\', SetupFile, '''']);

            % Manually configure VNA parameters
            % obj.Socket.SCPIwrite(':CALC1:PAR:COUN 1');
            % obj.Socket.SCPIwrite(':CALC1:PAR1:DEF S11');
            % obj.Socket.SCPIwrite(':CALC1:PAR1:FORM LINPH');
            % obj.Socket.SCPIwrite(':SENS1:HOLD:FUNC HOLD');
            obj.Socket.SCPIwrite([':SENS1:SWE:POIN ', numOfPointsStr]);
            obj.Socket.SCPIwrite(':SENS1:FREQ:STAR 4e9');
            obj.Socket.SCPIwrite(':SENS1:FREQ:STOP 40e9');
            fprintf('VNA configuration completed\n');
        end

        function checkOpcDone(obj)
            opc_done = obj.Socket.SCPIquery('*OPC?');

            if not(opc_done(1) == '1')
                fprintf('Error, Opc returned unexpected value. Ending code execution.\n');
                return
            end

        end

        function cleanup(obj)

            if ~isempty(obj.Socket)
                fprintf('Closing VNA connection...\n');
                obj.Socket.close;
            end

        end

        function delete(obj)
            obj.cleanup();
        end

    end

end
