import sys, re

with open(sys.argv[1], 'r') as f:
    content = f.read()

def replacer(match):
    text = match.group(0)
    # Swap primary -> onSurface
    text = text.replace('Theme.of(context).colorScheme.primary', 'Theme.of(context).colorScheme.onSurface')
    # Swap surface -> onPrimary
    text = text.replace('Theme.of(context).colorScheme.surface', 'Theme.of(context).colorScheme.onPrimary')
    return text

# We use regex to find carefully balanced parenthesis pairs for TextStyle( ... )
# Since regex for balanced parens is hard, we can just find 'style: TextStyle(' and replace until the next '),'
# Instead, let's just do a simpler targeted replace. There are NO text colors using primary outside of TextStyle or Icon.
# Wait, Icons might want onSurface too! Yes, Icons matching text colour should be onSurface.
# What about borders?
#   Border.all(...) and Container(color: ...)

def replacer_lines(text):
    lines = text.split('\n')
    new_lines = []
    for line in lines:
        if 'color: Theme.of(context).colorScheme.primary' in line and (
            'TextStyle' in line or 'style:' in line or 'Text' in line or 'Icon(' in line or 'color:' in line
        ):
            # Exclude box decorations / borders
            if 'Border.all' not in line and 'backgroundColor:' not in line and 'withAlpha' not in line:
                line = line.replace('Theme.of(context).colorScheme.primary', 'Theme.of(context).colorScheme.onSurface')
        
        if 'color: Theme.of(context).colorScheme.surface' in line and (
             'TextStyle' in line or 'Text(' in line or 'Icon(' in line or 'color:' in line
        ):
             if 'backgroundColor:' not in line:
                 line = line.replace('Theme.of(context).colorScheme.surface', 'Theme.of(context).colorScheme.onPrimary')
                 
        new_lines.append(line)
    return '\n'.join(new_lines)

new_content = replacer_lines(content)

with open(sys.argv[1], 'w') as f:
    f.write(new_content)
