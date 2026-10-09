function values = parseStudyNumericList(text)
%PARSESTUDYNUMERICLIST Parse finite numbers and start:step:stop without eval.
%   Commas/whitespace separate tokens. Each range and entire list <=10000 values.
arguments
    text (1,1) string
end
text = strtrim(text);
if startsWith(text,"[") && endsWith(text,"]"), text=extractBetween(text,2,strlength(text)-1); end
tokens = split(regexprep(text,'[,;\s]+',' '));
values = zeros(1,0);
for token=tokens.'
    parts=split(token,":"); numbers=str2double(parts);
    numericPattern='^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$';
    if isempty(token) || numel(parts)>3 || any(cellfun(@isempty,regexp(cellstr(parts),numericPattern,'once'))) || any(~isfinite(numbers))
        error("memsArray:InvalidNumericList","Use numbers separated by spaces/commas or start:step:stop ranges.");
    end
    if isscalar(numbers)
        addition=numbers;
    else
        step=1;
        if numel(numbers)==3, step=numbers(2); end
        if step==0 || (numbers(end)-numbers(1))*step<0 || abs((numbers(end)-numbers(1))/step)>9999
            error("memsArray:InvalidNumericRange","Range must be nonempty with a nonzero step and at most 10000 values.");
        end
        addition=numbers(1):step:numbers(end);
    end
    if numel(values)+numel(addition)>10000
        error("memsArray:NumericListTooLarge","Limit each axis to 10000 values.");
    end
    values=[values,addition]; %#ok<AGROW> bounded variable-length user input
end
end
