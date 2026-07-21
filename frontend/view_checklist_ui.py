with open('lib/screens/execution_review_screen.dart', 'r') as f:
    content = f.read()

start = content.find('Widget _buildChecklistItem')
end = content.find('Widget _buildLocationItem', start)
if end == -1:
    end = content.find('Widget _build', start + 30)

print(content[start:end])
