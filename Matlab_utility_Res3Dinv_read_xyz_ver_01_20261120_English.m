% res3dinv_xyz_gui() is a utility for reading XYZ files produced by Res3Dinv.
% all you need is shown in one GUI
% It identifies the number of blocks in the file and allows you to select
% the block of interest.
% If block No. 1 is selected, as is usually the case, the section already
% includes elevation. The selected section is plotted both as data points and as a
% color image with contours.
%
% Idea: Dr. N. Abu Zeid
% Former researcher, Department of Physics and Earth Sciences,
% University of Ferrara, Ferrara, Italy
% Email: teamgeofisica.ceg@gmail.com; a.nasser@unife.it
% Last modified: 20-Nov-2026
% Compatibility: MATLAB R2015 and later
%
% For questions, comments, suggestions, or to report an error, please email:
% teamgeofisica.ceg@gmail.com
%
% The code was written with the assistance of AI and tested using the
% example data provided: Example_3D_Res3Dinv_volume_3_profiles_use_Y_6_25.xyz (3D volume).
% use the Y_coordinate: 6.25 m and check that the results are idntical to those provided.
%
% The code:
% - Loads plain-text ASCII (XYZ) files produced by Res3Dinv.
% - Identifies the number of blocks.
% - Displays a short preview of the file.
% - Displays summary statistics for X, Y, elevation, resistivity, and the
%   number of data points.
% - Allows you to select a 2-D section using its Y-coordinate.
% - Displays the measured resistivity distribution using color.
% - Produces an interpolated resistivity image.
% - Allows automatic blanking of one or more areas as needed.
%
% NOTE: This code is designed for resistivity data. If your file contains
% chargeability values, the code must be modified to handle them. Support
% for chargeability is planned for a future update.

% to execute: copy in your favorite directory and excute res3dinv_xyz_gui

function res3dinv_xyz_gui()
% RES3DINV_XYZ_GUI
% GUI for reading, inspecting and extracting data from Res3Dinv .xyz files.
% Compatible with MATLAB R2015a/b.
%
% Column convention for the .xyz file:
%   col 1 = X, col 2 = Y, col 3 = Z (or elevation), col 4 = resistivity .

    % ================= SHARED STATE =================
    S.filename = '';
    S.allLines = {};
    S.blocks   = {};

    % ================= FIGURE ==========================
    hFig = figure('Name', 'Res3Dinv - Read .xyz file', ...
        'NumberTitle', 'off', 'Position', [80 80 950 650], ...
        'MenuBar', 'none', 'ToolBar', 'none', ...
        'Resize', 'on', 'HandleVisibility', 'callback', ...
        'Color', [0.94 0.94 0.94]);

    % --- Load button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Load .xyz file', ...
        'Units', 'pixels', 'Position', [20 590 160 35], ...
        'FontSize', 10, 'Callback', @cbLoad);

    % --- File name ---
    hLblFile = uicontrol(hFig, 'Style', 'text', ...
        'String', 'No file loaded', ...
        'Units', 'pixels', 'Position', [20 555 910 25], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, ...
        'BackgroundColor', get(hFig, 'Color'));

    % --- Preview title ---
    uicontrol(hFig, 'Style', 'text', ...
        'String', 'File preview and statistics (block 1):', ...
        'Units', 'pixels', 'Position', [20 525 910 20], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, ...
        'FontWeight', 'bold', 'BackgroundColor', get(hFig, 'Color'));

    % --- Text area ---
    hText = uicontrol(hFig, 'Style', 'edit', ...
        'String', '', 'Max', 2, 'Min', 0, ...
        'Units', 'pixels', 'Position', [20 150 910 370], ...
        'HorizontalAlignment', 'left', 'FontName', 'FixedWidth', ...
        'FontSize', 9, 'BackgroundColor', 'white', 'Enable', 'inactive');

    % --- "Extract and save block" button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Extract and save block...', ...
        'Units', 'pixels', 'Position', [20 95 210 40], ...
        'FontSize', 10, 'Callback', @cbSaveBlock);

    % --- "Extract section by Y" button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Extract section by Y...', ...
        'Units', 'pixels', 'Position', [250 95 210 40], ...
        'FontSize', 10, 'Callback', @cbSaveSection);

    % --- Save confirmation label ---
    hLblSectionSaved = uicontrol(hFig, 'Style', 'text', ...
        'String', '', ...
        'Units', 'pixels', 'Position', [470 100 260 25], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, ...
        'FontWeight', 'bold', 'ForegroundColor', [0 0.45 0], ...
        'BackgroundColor', get(hFig, 'Color'));

    % --- "Resistivity histogram" button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Resistivity histogram', ...
        'Units', 'pixels', 'Position', [20 45 210 40], ...
        'FontSize', 10, 'Callback', @cbHistRes);

    % --- "Show section" button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Show section', ...
        'Units', 'pixels', 'Position', [250 45 210 40], ...
        'FontSize', 10, 'Callback', @cbShowSection);

    % --- "Exit" button ---
    uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Exit', ...
        'Units', 'pixels', 'Position', [830 45 100 40], ...
        'FontSize', 10, 'FontWeight', 'bold', ...
        'ForegroundColor', [0.55 0 0], ...
        'Callback', @cbExit);

    % =================================================================
    % CALLBACK: LOAD FILE
    % =================================================================
    function cbLoad(~, ~)
        [fn, pathname] = uigetfile( ...
            {'*.xyz', 'XYZ file (*.xyz)'; '*.*', 'All files'}, ...
            'Select Res3Dinv .xyz file');
        if isequal(fn, 0), return; end
        fullpath = fullfile(pathname, fn);

        try
            [allLines, blocks] = parseXYZ(fullpath);
        catch ME
            errordlg(['Read error: ' ME.message], 'Error');
            return;
        end

        if isempty(blocks)
            warndlg('The file does not contain valid numeric data blocks.', 'Warning');
            return;
        end

        S.filename = fullpath;
        S.allLines = allLines;
        S.blocks   = blocks;

        set(hLblFile, 'String', ['File loaded: ' fullpath]);

        txt = {};
        txt{end+1} = '=== FIRST LINES OF THE FILE ===';
        nShow = min(15, numel(allLines));
        for i = 1:nShow
            txt{end+1} = allLines{i}; %#ok<AGROW>
        end
        if numel(allLines) > nShow
            txt{end+1} = sprintf('... (%d total lines in the file)', numel(allLines));
        end

        txt{end+1} = '';
        txt{end+1} = sprintf('=== DATA BLOCKS DETECTED: %d ===', numel(blocks));
        for k = 1:numel(blocks)
            nm = cleanBlockName(blocks{k}.name);
            txt{end+1} = sprintf('  Block %d [%d rows x %d cols]: %s', ...
                k, size(blocks{k}.data, 1), size(blocks{k}.data, 2), nm); %#ok<AGROW>
        end

        d = blocks{1}.data;
        txt{end+1} = '';
        txt{end+1} = '=== STATISTICS (block 1) ===';
        if size(d, 2) >= 4
            xF = d(:,1); xF = xF(isfinite(xF));
            yF = d(:,2); yF = yF(isfinite(yF));
            rF = d(:,4); rF = rF(isfinite(rF));
            if ~isempty(xF)
                txt{end+1} = sprintf('  X coordinate (col 1)  : min = %.4f  |  max = %.4f', ...
                    min(xF), max(xF));
            end
            if ~isempty(yF)
                txt{end+1} = sprintf('  Y coordinate (col 2)  : min = %.4f  |  max = %.4f  <-- used for sections', ...
                    min(yF), max(yF));
            end
            if ~isempty(rF)
                txt{end+1} = sprintf('  Resistivity (col 4)   : min = %.4e  |  max = %.4e', ...
                    min(rF), max(rF));
                txt{end+1} = sprintf('  Number of resistivity data read (col 4): %d', numel(rF));
            else
                txt{end+1} = '  Resistivity (col 4)   : no valid values (all NaN/Inf).';
            end
        else
            txt{end+1} = 'WARNING: block 1 has fewer than 4 columns.';
        end

        set(hText, 'String', txt);
    end

    % =================================================================
    % CALLBACK: SAVE BLOCK
    % =================================================================
    function cbSaveBlock(~, ~)
        if isempty(S.blocks)
            warndlg('No file loaded. Press "Load .xyz file" first.', 'Warning');
            return;
        end
        nB = numel(S.blocks);

        if nB == 1
            choice = 1;
        else
            names = cell(1, nB);
            for k = 1:nB
                names{k} = sprintf('Block %d - %s', k, cleanBlockName(S.blocks{k}.name));
            end
            [choice, ok] = listdlg('PromptString', ...
                'Select the block to extract and save:', ...
                'SelectionMode', 'single', 'ListString', names, ...
                'ListSize', [520 220]);
            if ~ok, return; end
        end

        [fnOut, pathOut] = uiputfile( ...
            {'*.txt','Text file (*.txt)'; '*.dat','DAT file (*.dat)'; '*.*','All files'}, ...
            'Save the block as...', sprintf('block_%d.txt', choice));
        if isequal(fnOut, 0), return; end
        fullOut = fullfile(pathOut, fnOut);

        d = S.blocks{choice}.data;
        fid = fopen(fullOut, 'w');
        if fid == -1
            errordlg('Cannot open the file for writing.', 'Error');
            return;
        end
        fmt = repmat('%.6e ', 1, size(d, 2));
        fmt = [fmt(1:end-1) '\n'];
        for i = 1:size(d, 1)
            fprintf(fid, fmt, d(i, :));
        end
        fclose(fid);

        msgbox(sprintf('Block %d saved to:\n%s', choice, fullOut), ...
            'Operation completed');
    end

    % =================================================================
    % CALLBACK: SAVE SECTION (Y = constant)
    % =================================================================
    function cbSaveSection(~, ~)
        if isempty(S.blocks)
            warndlg('No file loaded. Press "Load .xyz file" first.', 'Warning');
            return;
        end

        set(hLblSectionSaved, 'String', '');

        nB = numel(S.blocks);
        if nB == 1
            bIdx = 1;
        else
            names = cell(1, nB);
            for k = 1:nB
                names{k} = sprintf('Block %d - %s', k, cleanBlockName(S.blocks{k}.name));
            end
            [bIdx, ok] = listdlg('PromptString', ...
                'Select the block the section comes from:', ...
                'SelectionMode', 'single', 'ListString', names, ...
                'ListSize', [520 220]);
            if ~ok, return; end
        end

        d = S.blocks{bIdx}.data;
        if size(d, 2) < 4
            errordlg('The selected block does not contain at least 4 columns.', 'Error');
            return;
        end

        yVals   = d(:,2);
        yFinite = yVals(isfinite(yVals));
        if isempty(yFinite)
            errordlg('Column 2 (Y) is empty or contains only NaN/Inf.', 'Error');
            return;
        end
        yUniq = unique(yFinite);

        prompt = {sprintf( ...
            ['Enter the Y coordinate of the section to extract.\n' ...
             'Y range: %.3f -> %.3f (%d unique values)'], ...
             min(yUniq), max(yUniq), numel(yUniq))};
        answer = inputdlg(prompt, 'Section Y coordinate', 1, ...
            {num2str(mean(yUniq))});
        if isempty(answer), return; end
        yReq = str2double(answer{1});
        if isnan(yReq)
            errordlg('Invalid Y value.', 'Error');
            return;
        end

        [~, iMin] = min(abs(yUniq - yReq));
        yActual   = yUniq(iMin);
        tol       = computeToleranceY(yUniq);
        mask      = abs(yVals - yActual) <= tol;
        sectionData = d(mask, :);
        nSec        = size(sectionData, 1);

        if nSec == 0
            errordlg(sprintf('No data found for Y = %.4f (tol = %.3g).', ...
                yActual, tol), 'Error');
            return;
        end

        rF = sectionData(:,4); rF = rF(isfinite(rF));
        if isempty(rF)
            errordlg('No valid resistivity value in the section.', 'Error');
            return;
        end
        rmin = min(rF); rmax = max(rF);

        [fnOut, pathOut] = uiputfile( ...
            {'*.txt','Text file (*.txt)'; '*.*','All files'}, ...
            'Save the section as...', sprintf('section_Y_%.2f.txt', yActual));
        if isequal(fnOut, 0), return; end
        fullOut = fullfile(pathOut, fnOut);

        [~, fnOnly, ext] = fileparts(S.filename);
        fid = fopen(fullOut, 'w');
        if fid == -1
            errordlg('Cannot open the file for writing.', 'Error');
            return;
        end
        fprintf(fid, '%s\n',        [fnOnly ext]);
        fprintf(fid, '%.6f\n',      yActual);
        fprintf(fid, '%d\n',        nSec);
        fprintf(fid, '%.6e %.6e\n', rmin, rmax);

        fmt = repmat('%.6e ', 1, size(sectionData, 2));
        fmt = [fmt(1:end-1) '\n'];
        for i = 1:nSec
            fprintf(fid, fmt, sectionData(i, :));
        end
        fclose(fid);

        set(hLblSectionSaved, 'String', 'output file saved');

        msgbox(sprintf( ...
            ['Section saved to:\n%s\n\n' ...
             'Y used (nearest)        : %.4f\n' ...
             'Number of data          : %d\n' ...
             'Resistivity min (col 4) : %.4e\n' ...
             'Resistivity max (col 4) : %.4e'], ...
             fullOut, yActual, nSec, rmin, rmax), ...
            'Operation completed');
    end

    % =================================================================
    % CALLBACK: RESISTIVITY HISTOGRAM (filtered by Y)
    % =================================================================
    function cbHistRes(~, ~)
        if isempty(S.blocks)
            warndlg('No file loaded. Press "Load .xyz file" first.', 'Warning');
            return;
        end

        nB = numel(S.blocks);
        if nB == 1
            bIdx = 1;
        else
            names = cell(1, nB);
            for k = 1:nB
                names{k} = sprintf('Block %d - %s', k, cleanBlockName(S.blocks{k}.name));
            end
            [bIdx, ok] = listdlg('PromptString', ...
                'Select the block for the histogram:', ...
                'SelectionMode', 'single', 'ListString', names, ...
                'ListSize', [520 220]);
            if ~ok, return; end
        end

        d = S.blocks{bIdx}.data;
        if size(d, 2) < 4
            errordlg('The selected block does not contain at least 4 columns.', 'Error');
            return;
        end

        yVals   = d(:,2);
        yFinite = yVals(isfinite(yVals));
        if isempty(yFinite)
            errordlg('Column 2 (Y) is empty or contains only NaN/Inf.', 'Error');
            return;
        end
        yUniq = unique(yFinite);

        prompt = {sprintf( ...
            ['Enter the Y coordinate of the section for the histogram.\n' ...
             'Y range: %.4f -> %.4f (%d unique values)'], ...
             min(yUniq), max(yUniq), numel(yUniq))};
        answer = inputdlg(prompt, 'Y coordinate for histogram', 1, ...
            {num2str(mean(yUniq))});
        if isempty(answer), return; end
        yReq = str2double(answer{1});
        if isnan(yReq)
            errordlg('Invalid Y value.', 'Error');
            return;
        end

        [~, iMin] = min(abs(yUniq - yReq));
        yActual   = yUniq(iMin);
        tol       = computeToleranceY(yUniq);
        mask      = abs(yVals - yActual) <= tol;
        sectionData = d(mask, :);

        r = sectionData(:,4);
        r = r(isfinite(r));
        if isempty(r)
            errordlg('No valid resistivity value for the selected Y.', 'Error');
            return;
        end

        labels     = {'< 1','1-10','11-20','21-30','31-50','51-70','71-100', ...
                      '101-150','151-200','201-300','301-400','> 400'};
        upperEdges = [1 10 20 30 50 70 100 150 200 300 400];

        counts    = zeros(1, numel(labels));
        counts(1) = sum(r < upperEdges(1));
        for k = 2:numel(upperEdges)
            counts(k) = sum(r > upperEdges(k-1) & r <= upperEdges(k));
        end
        counts(end) = sum(r > upperEdges(end));

        hH = figure('Name', sprintf('Resistivity histogram - Y = %.3f', yActual), ...
            'NumberTitle', 'off', 'Color', 'white', ...
            'Position', [200 200 950 520]);
        ax = axes('Parent', hH);

        bar(ax, counts, 0.7, 'FaceColor', [0.30 0.55 0.80], 'EdgeColor', 'k');
        grid(ax, 'on');
        set(ax, 'XTick', 1:numel(labels), 'XTickLabel', labels, ...
            'XTickLabelRotation', 30, 'FontSize', 9);
        xlabel(ax, 'Resistivity classes (Ohm.m)', 'FontSize', 11);
        ylabel(ax, 'Number of data', 'FontSize', 11);
        title(ax, sprintf( ...
            ['Block %d | Y_{used} = %.3f, tol = %.3g | ' ...
             'N = %d / %d rows | Y_{unique} = %d'], ...
             bIdx, yActual, tol, size(sectionData,1), size(d, 1), numel(yUniq)), ...
            'FontSize', 10, 'FontWeight', 'bold');

        yTop = max(counts);
        if yTop <= 0, yTop = 1; end
        for k = 1:numel(counts)
            text(k, counts(k) + 0.02*yTop, sprintf('%d', counts(k)), ...
                'Parent', ax, ...
                'HorizontalAlignment', 'center', ...
                'VerticalAlignment', 'bottom', ...
                'FontSize', 8, 'FontWeight', 'bold');
        end
        set(ax, 'YLim', [0, yTop * 1.15]);
    end

    % =================================================================
    % CALLBACK: SHOW SECTION (Y = constant)
    % =================================================================
    function cbShowSection(~, ~)
        if isempty(S.blocks)
            warndlg('No file loaded. Press "Load .xyz file" first.', 'Warning');
            return;
        end

        nB = numel(S.blocks);
        if nB == 1
            bIdx = 1;
        else
            names = cell(1, nB);
            for k = 1:nB
                names{k} = sprintf('Block %d - %s', k, cleanBlockName(S.blocks{k}.name));
            end
            [bIdx, ok] = listdlg('PromptString', ...
                'Select the block for display:', ...
                'SelectionMode', 'single', 'ListString', names, ...
                'ListSize', [520 220]);
            if ~ok, return; end
        end

        d = S.blocks{bIdx}.data;
        if size(d, 2) < 4
            errordlg('The selected block does not contain at least 4 columns.', 'Error');
            return;
        end

        yVals   = d(:,2);
        yFinite = yVals(isfinite(yVals));
        if isempty(yFinite)
            errordlg('Column 2 (Y) is empty or contains only NaN/Inf.', 'Error');
            return;
        end
        yUniq = unique(yFinite);

        prompt = {sprintf( ...
            ['Enter the Y coordinate of the section to show.\n' ...
             'Y range: %.4f -> %.4f (%d unique values)'], ...
             min(yUniq), max(yUniq), numel(yUniq))};
        answer = inputdlg(prompt, 'Y coordinate for display', 1, ...
            {num2str(mean(yUniq))});
        if isempty(answer), return; end
        yReq = str2double(answer{1});
        if isnan(yReq)
            errordlg('Invalid Y value.', 'Error');
            return;
        end

        [~, iMin] = min(abs(yUniq - yReq));
        yActual   = yUniq(iMin);
        tol       = computeToleranceY(yUniq);
        mask      = abs(yVals - yActual) <= tol;
        sectionData = d(mask, :);

        if isempty(sectionData)
            errordlg(sprintf('No data found for Y = %.4f (tol = %.3g).', ...
                yActual, tol), 'Error');
            return;
        end

        showSectionFigure(sectionData, yActual, bIdx);
    end

    % =================================================================
    % CALLBACK: EXIT
    % =================================================================
    function cbExit(~, ~)
        if ~isempty(S.blocks)
            choice = questdlg( ...
                'Close the GUI? Any unsaved data will be lost.', ...
                'Confirm exit', ...
                'Exit', 'Cancel', 'Cancel');
            if ~strcmp(choice, 'Exit')
                return;
            end
        end
        delete(hFig);
    end

end   % <-- CLOSES res3dinv_xyz_gui


% =====================================================================
% LOCAL FUNCTIONS (outside the main function)
% =====================================================================

function tol = computeToleranceY(yUniq)
    if numel(yUniq) <= 1
        tol = 1e-6; return;
    end
    yRange = max(yUniq) - min(yUniq);
    if yRange <= 0
        tol = 1e-6; return;
    end
    dy = diff(sort(yUniq));
    noiseFloor = 1e-9 * (yRange + eps);
    dy = dy(dy > noiseFloor);
    if isempty(dy)
        tol = 1e-6 * yRange;
    else
        tol = min(dy) / 2;
    end
    if tol <= 0, tol = 1e-6; end
end

function s = cleanBlockName(rawName)
    s = strtrim(regexprep(rawName, '^\s*[\/%#]+\s*', ''));
    if isempty(s), s = strtrim(rawName); end
    if numel(s) > 60, s = [s(1:57) '...']; end
end

function [allLines, blocks] = parseXYZ(fullpath)
    fid = fopen(fullpath, 'r');
    if fid == -1
        error('Cannot open the file: %s', fullpath);
    end
    allLines = {};
    while true
        tline = fgetl(fid);
        if ~ischar(tline), break; end
        allLines{end+1} = tline; %#ok<AGROW>
    end
    fclose(fid);

    blocks      = {};
    currentName = 'Initial block';
    currentData = [];

    for i = 1:numel(allLines)
        line = strtrim(allLines{i});
        if isempty(line), continue; end
        firstChar = line(1);

        isCommentChar  = (firstChar == '/' || firstChar == '%' || firstChar == '#');
        isLetterMask   = isletter(line) & (line ~= 'e') & (line ~= 'E');
        hasRealLetters = any(isLetterMask(:));

        if isCommentChar || hasRealLetters
            if ~isempty(currentData)
                blocks{end+1} = struct('name', currentName, 'data', currentData); %#ok<AGROW>
                currentData = [];
            end
            currentName = line;
        else
            vals = sscanf(line, '%f');
            if isempty(vals), continue; end
            vals = vals(:)';

            if isempty(currentData)
                currentData = vals;
            elseif numel(vals) == size(currentData, 2)
                currentData(end+1, :) = vals; %#ok<AGROW>
            else
                blocks{end+1} = struct('name', currentName, 'data', currentData); %#ok<AGROW>
                currentData  = vals;
                currentName  = sprintf('Block %d', numel(blocks) + 1);
            end
        end
    end
    if ~isempty(currentData)
        blocks{end+1} = struct('name', currentName, 'data', currentData);
    end
end

function showSectionFigure(sectionData, yActual, bIdx)
% SHOWSECTIONFIGURE Displays the (X, Z) resistivity section.
% Architecture without nested functions (robust in R2015):
%   - the state lives in getappdata(hFig, 'SecData');
%   - the callbacks are top-level functions that read/write appdata
%     and call redrawSection(hFig).

    x = sectionData(:,1);
    z = sectionData(:,3);
    r = sectionData(:,4);

    valid = isfinite(x) & isfinite(z) & isfinite(r) & (r > 0);
    x = x(valid); z = z(valid); r = r(valid);
    if isempty(r)
        errordlg('No valid data for the section plot (r > 0).', 'Error');
        return;
    end
    logR = log10(r);

    hFig = figure('Name', sprintf('Resistivity section - Y = %.3f', yActual), ...
        'NumberTitle', 'off', 'Color', 'white', ...
        'Position', [150 150 1020 680]);

    cmapList = {'jet','parula','hot','cool','gray','bone','copper', ...
                'spring','summer','autumn','winter','hsv','lines','pink'};

    % ---------- Row 1 ----------
    hLblCm = uicontrol(hFig, 'Style', 'text', 'String', 'Colormap:', ...
        'Units', 'normalized', 'Position', [0.02 0.955 0.07 0.025], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, 'BackgroundColor', 'w');

    hPopup = uicontrol(hFig, 'Style', 'popupmenu', ...
        'String', cmapList, 'Value', 1, ...
        'Units', 'normalized', 'Position', [0.09 0.955 0.13 0.030], ...
        'FontSize', 10, 'Callback', @cbSecCm);

    hInvertBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Invert Z', ...
        'Units', 'normalized', 'Position', [0.24 0.952 0.11 0.033], ...
        'FontSize', 10, 'Callback', @cbSecInvert);

    hModeBtn = uicontrol(hFig, 'Style', 'pushbutton', ...
        'String', 'Interpolate + contour', ...
        'Units', 'normalized', 'Position', [0.37 0.952 0.20 0.033], ...
        'FontSize', 10, 'Callback', @cbSecToggleMode);

    hSaveBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Save figure...', ...
        'Units', 'normalized', 'Position', [0.80 0.950 0.18 0.035], ...
        'FontSize', 10, 'FontWeight', 'bold', 'Callback', @cbSecSave);

    % ---------- Row 2 ----------
    hLblLim = uicontrol(hFig, 'Style', 'text', 'String', 'Color limits (Ohm·m):', ...
        'Units', 'normalized', 'Position', [0.02 0.910 0.15 0.025], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, 'BackgroundColor', 'w');

    hLblMin = uicontrol(hFig, 'Style', 'text', 'String', 'Min', ...
        'Units', 'normalized', 'Position', [0.18 0.910 0.03 0.025], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, 'BackgroundColor', 'w');

    hEditMin = uicontrol(hFig, 'Style', 'edit', 'String', '', ...
        'Units', 'normalized', 'Position', [0.21 0.910 0.08 0.030], ...
        'FontSize', 10, 'BackgroundColor', 'w');

    hLblMax = uicontrol(hFig, 'Style', 'text', 'String', 'Max', ...
        'Units', 'normalized', 'Position', [0.30 0.910 0.03 0.025], ...
        'HorizontalAlignment', 'left', 'FontSize', 10, 'BackgroundColor', 'w');

    hEditMax = uicontrol(hFig, 'Style', 'edit', 'String', '', ...
        'Units', 'normalized', 'Position', [0.33 0.910 0.08 0.030], ...
        'FontSize', 10, 'BackgroundColor', 'w');

    hApplyBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Apply', ...
        'Units', 'normalized', 'Position', [0.43 0.908 0.08 0.033], ...
        'FontSize', 10, 'Callback', @cbSecApplyClim);

    hResetBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Auto reset', ...
        'Units', 'normalized', 'Position', [0.52 0.908 0.10 0.033], ...
        'FontSize', 10, 'Callback', @cbSecResetClim);
    
    hMaskBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Add mask', ...
        'Units', 'normalized', 'Position', [0.64 0.908 0.15 0.033], ...
        'FontSize', 10, 'Callback', @cbSecAddMask);

    hClearMaskBtn = uicontrol(hFig, 'Style', 'pushbutton', 'String', 'Remove mask', ...
        'Units', 'normalized', 'Position', [0.81 0.908 0.15 0.033], ...
        'FontSize', 10, 'Callback', @cbSecClearMask);

    hControls = [hLblCm, hPopup, hInvertBtn, hModeBtn, hSaveBtn, ...
                 hLblLim, hLblMin, hEditMin, hLblMax, hEditMax, ...
                 hApplyBtn, hResetBtn, hMaskBtn, hClearMaskBtn];

    % ---------- Axes ----------
    ax = axes('Parent', hFig, 'Position', [0.08 0.10 0.82 0.78]);

    % ---------- State ----------
    state = struct();
    state.mode    = 'scatter';
    state.invertZ = false;
    state.x       = x;
    state.z       = z;
    state.logR    = logR;
    state.cmin    = min(logR);
    state.cmax    = max(logR);
    if state.cmin == state.cmax
        state.cmin = state.cmin - 0.5;
        state.cmax = state.cmax + 0.5;
    end
    state.cminAuto = state.cmin;
    state.cmaxAuto = state.cmax;
    state.xGrid    = [];
    state.zGrid    = [];
    state.RG       = [];
    state.hasGrid  = false;
    state.xGrid    = [];
    state.zGrid    = [];
    state.RG       = [];
    state.hasGrid  = false;
    
        % --- Interpolated grid (Natural Neighbor + smoothing) ---
    xU = unique(x); zU = unique(z);
    if numel(xU) >= 2 && numel(zU) >= 2
        dx = median(diff(sort(xU)));
        dz = median(diff(sort(zU)));
        if dx > 0 && dz > 0
            xGrid = min(xU):dx:max(xU);
            zGrid = min(zU):dz:max(zU);
            if numel(xGrid) >= 2 && numel(zGrid) >= 2
                [XG, ZG] = meshgrid(xGrid, zGrid);

                RG = [];

                % 1) Smooth interpolation with 'natural'
                try
                    F = scatteredInterpolant(x, z, logR, 'natural', 'none');
                    RG = F(XG, ZG);
                catch MEgrid
                    fprintf('[showSectionFigure] natural failed: %s\n', MEgrid.message);
                end

                % 2) Fallback to 'nearest' if 'natural' did not produce anything
                if isempty(RG)
                    try
                        RG = griddata(x, z, logR, XG, ZG, 'nearest');
                    catch
                        RG = [];
                    end
                end

                % 3) Filling of NaNs (edges outside the convex hull)
                if ~isempty(RG) && any(isnan(RG(:)))
                    try
                        RG_fill = griddata(x, z, logR, XG, ZG, 'nearest');
                        RG(isnan(RG)) = RG_fill(isnan(RG));
                    catch
                        % if the fill fails, leave the NaNs
                    end
                end

                % 4) Gaussian smoothing (base MATLAB, no Toolbox)
                if ~isempty(RG)
                    sigma = 1.5;
                    sz    = 5;
                    [xx, yy] = meshgrid(-(sz-1)/2:(sz-1)/2, -(sz-1)/2:(sz-1)/2);
                    h  = exp(-(xx.^2 + yy.^2) / (2*sigma^2));
                    h  = h / sum(h(:));

                    pad    = (sz-1)/2;
                    RG_pad = [repmat(RG(1,:),   pad, 1); RG; repmat(RG(end,:),   pad, 1)];
                    RG_pad = [repmat(RG_pad(:,1), 1, pad), RG_pad, repmat(RG_pad(:,end), 1, pad)];

                    RG = conv2(RG_pad, h, 'valid');
                end

                % 5) Validation and saving into the state
                if ~isempty(RG) && ...
                        size(RG,1) == numel(zGrid) && ...
                        size(RG,2) == numel(xGrid) && ...
                        any(isfinite(RG(:)))
                    state.xGrid   = xGrid(:)';
                    state.zGrid   = zGrid(:)';
                    state.RG      = RG;
                    state.hasGrid = true;
                    fprintf('[showSectionFigure] Grid OK: %d x %d (natural + smoothing)\n', ...
                        numel(xGrid), numel(zGrid));
                else
                    fprintf('[showSectionFigure] Grid discarded or incomplete.\n');
                end
            end
        end
    end
% ---------- Mask initialization ----------
    state.maskGrid   = true(size(state.RG));
    state.maskPoints = true(size(state.x));
    
    % --- Apply the topography mask ---
    if state.hasGrid && ~isempty(x)
        % Extract the topography (max Z for each X)
        % Assume Z is the elevation: the highest point is the surface
        % The only case where the logic should be inverted is if the Z axis indicated
        % depth with values increasing downward (e.g. 0 at the surface,
        % +100 at depth): in that case min(z) should be used
        xU = unique(x);
        z_surf_vals = zeros(size(xU));
        for k = 1:numel(xU)
            z_surf_vals(k) = max(z(x == xU(k))); 
        end
        
        % Interpolate the surface elevation along the xGrid
        z_surf_grid = interp1(xU, z_surf_vals, state.xGrid, 'linear', 'extrap');
        
        % Build the 2D surface (same size as RG)
        ZG_surf = repmat(z_surf_grid, numel(state.zGrid), 1);
        
        % Identify the air (grid points above the surface)
        [XG, ZG] = meshgrid(state.xGrid, state.zGrid);
        inAir = ZG > ZG_surf;
        
        % Save the topography mask (base mask)
        state.maskTopoGrid = true(size(state.RG));
        state.maskTopoGrid(inAir) = false;
    else
        state.maskTopoGrid = true(size(state.RG));
    end
    
    % The initial visible mask coincides with the topographic one
    state.maskGrid = state.maskTopoGrid;
    % ---------- Save everything into appdata ----------
    D = struct();
    D.hFig       = hFig;
    D.ax         = ax;
    D.state      = state;
    D.hControls  = hControls;
    D.hEditMin   = hEditMin;
    D.hEditMax   = hEditMax;
    D.hPopup     = hPopup;
    D.hModeBtn   = hModeBtn;
    D.hMaskBtn   = hMaskBtn;        % <-- KEY ADDITION
    D.hClearMaskBtn = hClearMaskBtn; % <-- KEY ADDITION
    D.cbHandle   = [];
    D.cmapList   = cmapList;
    D.yActual    = yActual;
    D.bIdx       = bIdx;
    setappdata(hFig, 'SecData', D);

    % ---------- First draw ----------
    redrawSection(hFig);

    % ---------- CloseRequest ----------
    set(hFig, 'CloseRequestFcn', @cbSecCloseRequest);
end

% =====================================================================
% Top-level helper and callbacks (outside showSectionFigure)
% =====================================================================

function redrawSection(hFig)
    if ~ishandle(hFig), return; end
    D = getappdata(hFig, 'SecData');
    if isempty(D), return; end

    ax    = D.ax;
    state = D.state;
    if ~ishandle(ax), return; end

    cla(ax);

    % Manual CLim BEFORE drawing
    set(ax, 'CLimMode', 'manual');
    set(ax, 'CLim', [state.cmin state.cmax]);

    % ---- Drawing ----
    if strcmp(state.mode, 'scatter') || ~state.hasGrid
        x_disp = state.x(state.maskPoints);
        z_disp = state.z(state.maskPoints);
        logR_disp = state.logR(state.maskPoints);
        
        if isempty(x_disp)
            text(ax, 0.5, 0.5, 'All data are masked', ...
                'Units', 'normalized', 'HorizontalAlignment', 'center', 'FontSize', 12);
        else
            scatter(ax, x_disp, z_disp, 40, logR_disp, 'filled');
        end
    else
        % Copy the matrix and apply NaNs in masked areas
        RG_disp = state.RG;
        RG_disp(~state.maskGrid) = NaN; 
        
        drew = false;
        try
             % Create the transparency matrix: 1 where data exists, 0 where NaN
            alphaData = double(~isnan(RG_disp));
            
            image('Parent', ax, ...
                  'CData', RG_disp, ...
                  'XData', state.xGrid, ...
                  'YData', state.zGrid, ...
                  'CDataMapping', 'scaled', ...
                  'AlphaData', alphaData, ...
                  'AlphaDataMapping', 'none');
                  
            set(ax, 'YDir', 'normal');
            set(ax, 'Color', 'w'); % Force the axes background to white
            drew = true;
        catch MEimg
            fprintf('[redrawSection] image failed: %s\n', MEimg.message);
        end
        
        if drew
            hold(ax, 'on');
            try
                contour(ax, state.xGrid, state.zGrid, RG_disp, 12, 'LineColor', 'k', 'LineWidth', 1.0);
            catch MEcont
                fprintf('[redrawSection] contour failed: %s\n', MEcont.message);
            end
            hold(ax, 'off');
        else
            x_disp = state.x(state.maskPoints);
            z_disp = state.z(state.maskPoints);
            logR_disp = state.logR(state.maskPoints);
            scatter(ax, x_disp, z_disp, 40, logR_disp, 'filled');
        end
    end

    % ---- YDir ----
    if state.invertZ
        set(ax, 'YDir', 'reverse');
    else
        set(ax, 'YDir', 'normal');
    end

    % ---- Colormap ----
    cmapName = D.cmapList{get(D.hPopup, 'Value')};
    try
        colormap(hFig, feval(cmapName, 256));
    catch
        colormap(hFig, jet(256));
    end

    % ---- Destroy and recreate the colorbar ----
    if ~isempty(D.cbHandle) && ishandle(D.cbHandle)
        try, delete(D.cbHandle); catch, end
    end
    D.cbHandle = [];

    set(ax, 'CLimMode', 'manual');
    set(ax, 'CLim', [state.cmin state.cmax]);
    caxis(ax, [state.cmin state.cmax]);

    D.cbHandle = colorbar('peer', ax);

    % FIX: explicitly force the colorbar limits
    try
        set(D.cbHandle, 'Limits', [state.cmin state.cmax]);
        set(D.cbHandle, 'LimitsMode', 'manual');
    catch
    end

    set(ax, 'CLimMode', 'manual');
    set(ax, 'CLim', [state.cmin state.cmax]);
    caxis(ax, [state.cmin state.cmax]);

    % ---- Colorbar ticks and labels ----
    cbTicks = linspace(state.cmin, state.cmax, 6);
    set(D.cbHandle, 'YTick', cbTicks);
    
    % Labels formatted in Ohm·m (natural values, not log10)
    cbLabels = arrayfun(@(v) sprintf('%.3g', 10^v), cbTicks, 'UniformOutput', false);
    set(D.cbHandle, 'YTickLabel', cbLabels);
    
    ylabel(D.cbHandle, 'Resistivity (Ohm·m)', 'FontSize', 10);

    % ---- Labels and title ----
    xlabel(ax, 'X (m)', 'FontSize', 11);
    ylabel(ax, 'Z (m)', 'FontSize', 11);
    modeStr = 'points';
    if ~strcmp(state.mode, 'scatter') && state.hasGrid
        modeStr = 'interpolated + contour';
    end
    title(ax, sprintf( ...
        'Resistivity section - Y = %.3f, Block %d (N = %d data) [%s]', ...
        D.yActual, D.bIdx, sum(state.maskPoints), modeStr), ...
        'FontSize', 12, 'FontWeight', 'bold');
    box(ax, 'on');
    
    % ---- Force axis ticks to integer values ----
    xl = xlim(ax);
    zl = ylim(ax);
    
    % --- X axis ---
    rangeX = diff(xl);
    if rangeX > 0
        rawStepX = rangeX / 6;
        mag = 10^floor(log10(rawStepX));
        res = rawStepX / mag;
        if res < 1.5,      stepX = 1 * mag;
        elseif res < 3,    stepX = 2 * mag;
        elseif res < 7,    stepX = 5 * mag;
        else,              stepX = 10 * mag;
        end
    else
        stepX = 1;
    end
    stepX = max(1, round(stepX)); % Ensure the step is an integer (minimum 1)
    
    x1 = ceil(xl(1) / stepX) * stepX;
    x2 = floor(xl(2) / stepX) * stepX;
    if x1 <= x2
        xTicks = x1 : stepX : x2;
    else
        xTicks = round(mean(xl));
    end
    set(ax, 'XTick', xTicks);
    set(ax, 'XTickLabel', arrayfun(@(v) sprintf('%d', v), xTicks, 'UniformOutput', false));

    % --- Z axis ---
    rangeZ = diff(zl);
    if rangeZ > 0
        rawStepZ = rangeZ / 7;
        mag = 10^floor(log10(rawStepZ));
        res = rawStepZ / mag;
        if res < 1.5,      stepZ = 1 * mag;
        elseif res < 3,    stepZ = 2 * mag;
        elseif res < 7,    stepZ = 5 * mag;
        else,              stepZ = 10 * mag;
        end
    else
        stepZ = 1;
    end
    stepZ = max(1, round(stepZ)); % Ensure the step is an integer (minimum 1)
    
    z1 = ceil(min(zl) / stepZ) * stepZ;
    z2 = floor(max(zl) / stepZ) * stepZ;
    if z1 <= z2
        zTicks = z1 : stepZ : z2;
    else
        zTicks = round(mean(zl));
    end
    set(ax, 'YTick', zTicks);
    set(ax, 'YTickLabel', arrayfun(@(v) sprintf('%d', v), zTicks, 'UniformOutput', false));
    
    % Improve visibility (outward ticks and more readable font)
    set(ax, 'TickDir', 'out', 'FontSize', 10, 'Layer', 'top');
    
    % ---- Save updates into appdata ----
    setappdata(hFig, 'SecData', D);
end

function hFig = figFromCallback(src)
    hFig = ancestor(src, 'figure');
    if isempty(hFig), hFig = gcbf; end
    if isempty(hFig), hFig = gcf; end
end

function cbSecCm(src, ~)
    hFig = figFromCallback(src);
    redrawSection(hFig);
end

function cbSecInvert(src, ~)
    hFig = figFromCallback(src);
    D = getappdata(hFig, 'SecData');
    D.state.invertZ = ~D.state.invertZ;
    setappdata(hFig, 'SecData', D);
    redrawSection(hFig);
end

function cbSecToggleMode(src, ~)
    hFig = figFromCallback(src);
    D = getappdata(hFig, 'SecData');
    if strcmp(D.state.mode, 'scatter')
        if ~D.state.hasGrid
            warndlg(['Cannot interpolate: irregular grid ' ...
                     'or insufficient data for contour.'], ...
                     'Interpolation not available');
            return;
        end
        D.state.mode = 'interp';
        set(D.hModeBtn, 'String', 'Back to points');
    else
        D.state.mode = 'scatter';
        set(D.hModeBtn, 'String', 'Interpolate + contour');
    end
    setappdata(hFig, 'SecData', D);
    redrawSection(hFig);
end

function cbSecApplyClim(src, ~)
    hFig = figFromCallback(src);
    D = getappdata(hFig, 'SecData');
    vmin = str2double(get(D.hEditMin, 'String'));
    vmax = str2double(get(D.hEditMax, 'String'));
    if isnan(vmin) || isnan(vmax) || vmin <= 0 || vmax <= 0
        errordlg('The limits must be positive numbers (Ohm·m).', 'Invalid values');
        return;
    end
    if vmin >= vmax
        errordlg('The minimum must be strictly less than the maximum.', 'Invalid values');
        return;
    end
    D.state.cmin = log10(vmin);
    D.state.cmax = log10(vmax);
    setappdata(hFig, 'SecData', D);
    redrawSection(hFig);
end

function cbSecResetClim(src, ~)
    hFig = figFromCallback(src);
    D = getappdata(hFig, 'SecData');
    D.state.cmin = D.state.cminAuto;
    D.state.cmax = D.state.cmaxAuto;
    set(D.hEditMin, 'String', sprintf('%.4g', 10^D.state.cmin));
    set(D.hEditMax, 'String', sprintf('%.4g', 10^D.state.cmax));
    setappdata(hFig, 'SecData', D);
    redrawSection(hFig);
end

function ok = doSaveSectionFig(hFig)
    ok = false;
    D = getappdata(hFig, 'SecData');
    if isempty(D), return; end
    yActual = D.yActual;

    choice = questdlg('In which format do you want to save the figure?', ...
        'Save figure', '.fig', '.jpg', 'Cancel', '.fig');
    if isempty(choice) || strcmp(choice, 'Cancel')
        return;
    end

    if strcmp(choice, '.fig')
        [fn, path] = uiputfile({'*.fig','MATLAB Figure (*.fig)'}, ...
            'Save the figure .fig...', sprintf('section_Y_%.2f.fig', yActual));
        if isequal(fn, 0), return; end
        try
            savefig(hFig, fullfile(path, fn));
            ok = true;
        catch ME
            errordlg(['Error saving .fig: ' ME.message], 'Error');
        end
    elseif strcmp(choice, '.jpg')
        [fn, path] = uiputfile({'*.jpg','JPEG (*.jpg)'}, ...
            'Save the figure .jpg...', sprintf('section_Y_%.2f.jpg', yActual));
        if isequal(fn, 0), return; end
        fullpath = fullfile(path, fn);
        if isempty(regexpi(fn, '\.jpe?g$', 'once'))
            fullpath = [fullpath '.jpg'];
        end
        try
            set(D.hControls, 'Visible', 'off');
            drawnow;
            try
                print(hFig, fullpath, '-djpeg', '-r300');
            catch
                saveas(hFig, fullpath, 'jpg');
            end
            set(D.hControls, 'Visible', 'on');
            ok = true;
        catch ME
            set(D.hControls, 'Visible', 'on');
            errordlg(['Error saving .jpg: ' ME.message], 'Error');
        end
    end
end

function cbSecSave(src, ~)
    hFig = figFromCallback(src);
    doSaveSectionFig(hFig);
end

function cbSecAddMask(src, ~)
    hFig = figFromCallback(src);
    if ~ishandle(hFig), return; end
    D = getappdata(hFig, 'SecData');
    if isempty(D), return; end

    % If D.hMaskBtn for some reason does not exist, exit without errors
    if ~isfield(D, 'hMaskBtn') || ~ishandle(D.hMaskBtn)
        errordlg('Button handle not found in appdata.', 'State error');
        return;
    end

    % Visual feedback
    set(D.hMaskBtn, 'String', 'Draw polygon...');
    set(D.hMaskBtn, 'BackgroundColor', [0.9 0.9 0.5]);
    set(hFig, 'Pointer', 'crosshair');
    drawnow;

    title(D.ax, 'Select the polygon vertices. Press ENTER or right-click to finish.', ...
        'FontSize', 10, 'Color', 'r');

    xPoly = [];
    yPoly = [];
    
    hold(D.ax, 'on');
    hLine = plot(D.ax, NaN, NaN, 'r--', 'LineWidth', 2);
    hold(D.ax, 'off');

    try
        while true
            [xi, yi, button] = ginput(1);
            if isempty(xi) || ~ishandle(hFig), break; end
            
            xPoly(end+1) = xi;
            yPoly(end+1) = yi;
            
            if numel(xPoly) >= 2 && ishandle(hLine)
                set(hLine, 'XData', [xPoly, xPoly(1)], 'YData', [yPoly, yPoly(1)]);
            end
            
            if button == 3 % Right button = closes the polygon
                break;
            end
        end
    catch
        % Cancelled or figure closed
    end

    % Restore the GUI
    if exist('hLine', 'var') && ishandle(hLine), delete(hLine); end
    
    if ishandle(hFig)
        set(hFig, 'Pointer', 'arrow');
        if ishandle(D.hMaskBtn)
            set(D.hMaskBtn, 'String', 'Add mask');
            set(D.hMaskBtn, 'BackgroundColor', [0.94 0.94 0.94]);
        end
    else
        return;
    end

    % Apply the mask if the polygon has at least 3 points
    if numel(xPoly) >= 3
        if D.state.hasGrid
            [XG, ZG] = meshgrid(D.state.xGrid, D.state.zGrid);
            inGrid = inpolygon(XG, ZG, xPoly, yPoly);
            D.state.maskGrid(inGrid) = false; 
        end
        
        inPts = inpolygon(D.state.x, D.state.z, xPoly, yPoly);
        D.state.maskPoints(inPts) = false;
        
        setappdata(hFig, 'SecData', D);
    end

    redrawSection(hFig);
end

function cbSecClearMask(src, ~)
    hFig = figFromCallback(src);
    if ~ishandle(hFig), return; end
    D = getappdata(hFig, 'SecData');
    if isempty(D), return; end

    if D.state.hasGrid
        % Restore the base mask (topography), not "all visible"
        D.state.maskGrid = D.state.maskTopoGrid;
    end
    D.state.maskPoints = true(size(D.state.x));
    
    setappdata(hFig, 'SecData', D);
    redrawSection(hFig);
end

function cbSecCloseRequest(src, ~)
    hFig = figFromCallback(src);
    if ~ishandle(hFig), return; end
    choice = questdlg('Do you want to save the figure before closing?', ...
        'Close figure', 'Yes', 'No', 'Cancel', 'Yes');
    if isempty(choice) || strcmp(choice, 'Cancel')
        return;
    end
    if strcmp(choice, 'Yes')
        if ~doSaveSectionFig(hFig)
            return;
        end
    end
    delete(hFig);
end