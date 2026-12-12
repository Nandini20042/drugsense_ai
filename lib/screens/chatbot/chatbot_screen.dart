import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/history_sync_provider.dart';
import '../../models/prediction_model.dart';
import '../../services/chatbot_service.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final ChatbotService _chatbotService = ChatbotService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  // Settings State
  String _provider = 'OpenAI';
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Insert welcome message
    _messages.add({
      'role': 'assistant',
      'content': 'Welcome to the **DrugSense AI Copilot**! 🧬\n\n'
          'I am your scientific assistant specialized in bioinformatics, drug-target interactions, and molecular structure analytics.\n\n'
          'Ask me about **Kd affinity scales**, **cLogP lipophilicity**, **chemical SMILES structures**, or select a quick query chip below.',
    });
    _loadApiSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedChatHistory();
    });
  }

  Future<void> _loadSavedChatHistory() async {
    if (!mounted) return;
    final historyProvider = Provider.of<HistorySyncProvider>(context, listen: false);
    await historyProvider.loadChatHistory();
    if (!mounted || historyProvider.chatHistory.isEmpty) return;

    setState(() {
      // Keep welcome message at index 0, append saved conversations oldest -> newest
      final welcome = _messages.first;
      _messages
        ..clear()
        ..add(welcome);
      for (final record in historyProvider.chatHistory.reversed) {
        _messages.add({
          'role': 'user',
          'content': record.question,
          'historyId': record.id.toString(),
        });
        _messages.add({
          'role': 'assistant',
          'content': record.answer,
          'historyId': record.id.toString(),
        });
      }
    });
    _scrollToBottom();
  }

  void _loadApiSettings() async {
    final config = await _chatbotService.getApiConfig();
    setState(() {
      _provider = config['provider'] ?? 'OpenAI';
      _apiKeyController.text = config['apiKey'] ?? '';
      _modelController.text = config['model'] ?? '';
    });
  }

  void _saveApiSettings() async {
    await _chatbotService.saveApiConfig(
      apiKey: _apiKeyController.text.trim(),
      provider: _provider,
      model: _modelController.text.trim(),
    );
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI configuration updated (API mode: ${_apiKeyController.text.isEmpty ? "Simulation Mode" : "Live $_provider Mode"})'),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'content': text.trim()});
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    // Prepare active prediction context if available
    final predictionProvider = Provider.of<PredictionProvider>(context, listen: false);
    String? contextStr;
    if (predictionProvider.predictions.isNotEmpty) {
      final sorted = List<PredictionModel>.from(predictionProvider.predictions)
        ..sort((a, b) => b.predictionDate.compareTo(a.predictionDate));
      final latest = sorted.first;
      contextStr = "Compound name: ${latest.drug.name}, SMILES: ${latest.drug.smiles}, Formula: ${latest.drug.formula}, Molecular Weight: ${latest.drug.molecularWeight.toStringAsFixed(2)} g/mol, Target protein: ${latest.protein.name} (UniProt ID: ${latest.protein.uniprotId}, Gene Code: ${latest.protein.geneName}), Predicted Kd: ${latest.affinityKd.toStringAsFixed(2)} nM, Binding IC50: ${latest.affinityIC50.toStringAsFixed(2)} nM, Binding Confidence: ${(latest.bindingConfidence * 100).toStringAsFixed(1)}%, Category: ${latest.isActive ? "Active Binding" : "Weak/Non-binding"}.";
    }

    // Retrieve conversation history
    final history = _messages
        .where((msg) => msg['role'] != 'system')
        .take(_messages.length - 1) // exclude the one we just added
        .map((msg) => {
              'role': msg['role'] ?? 'user',
              'content': msg['content'] ?? '',
            })
        .toList();

    try {
      final historyProvider =
          Provider.of<HistorySyncProvider>(context, listen: false);
      final response = await _chatbotService.getResponse(
        text,
        history,
        currentPredictionContext: contextStr,
      );

      final savedRecord = await historyProvider.saveChat(text.trim(), response);

      if (!mounted) return;
      setState(() {
        if (savedRecord != null && _messages.length >= 2) {
          _messages[_messages.length - 1]['historyId'] = savedRecord.id.toString();
        }
        _messages.add({
          'role': 'assistant',
          'content': response,
          if (savedRecord != null) 'historyId': savedRecord.id.toString(),
        });
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Sorry, an error occurred while generating a response. Details: $e'
        });
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _showSavedHistoryModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer<HistorySyncProvider>(
          builder: (context, historyProvider, _) {
            final records = historyProvider.chatHistory;
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.35,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Saved Chat History',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkColor,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
                            tooltip: 'Refresh',
                            onPressed: () => historyProvider.loadChatHistory(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (historyProvider.isLoadingChat)
                        const Expanded(
                          child: Center(
                            child: CircularProgressIndicator(color: AppTheme.primaryColor),
                          ),
                        )
                      else if (records.isEmpty)
                        const Expanded(
                          child: Center(
                            child: Text(
                              'No saved conversations found yet.',
                              style: TextStyle(color: AppTheme.textMediumColor),
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: records.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = records[index];
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.backgroundColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.black12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.question,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppTheme.textDarkColor,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: Colors.red.shade700,
                                          ),
                                          tooltip: 'Delete record',
                                          onPressed: () async {
                                            final deleted =
                                                await historyProvider.deleteChat(item.id);
                                            if (deleted && mounted) {
                                              setState(() {
                                                _messages.removeWhere(
                                                  (m) => m['historyId'] == item.id.toString(),
                                                );
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.answer,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMediumColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.createdAt.toString().substring(0, 16),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textLightColor,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'AI Chatbot Configuration',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkColor,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppTheme.textMediumColor),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Provider Dropdown
                  const Text('API PROVIDER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _provider,
                        dropdownColor: AppTheme.secondaryBackground,
                        isExpanded: true,
                        style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
                        items: ['OpenAI', 'Groq'].map((p) {
                          return DropdownMenuItem<String>(
                            value: p,
                            child: Text(p),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              _provider = val;
                            });
                            setState(() {
                              _provider = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // API Key
                  const Text('API KEY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _apiKeyController,
                    obscureText: true,
                    style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Paste your ${_provider} API key here',
                      hintStyle: const TextStyle(color: AppTheme.textLightColor),
                      filled: true,
                      fillColor: AppTheme.backgroundColor,
                      prefixIcon: const Icon(Icons.key, color: AppTheme.primaryColor, size: 18),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Custom Model (Optional)
                  const Text('CUSTOM MODEL NAME (OPTIONAL)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _modelController,
                    style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: _provider == 'Groq' ? 'e.g., llama-3.3-70b-specdec' : 'e.g., gpt-4o-mini',
                      hintStyle: const TextStyle(color: AppTheme.textLightColor),
                      filled: true,
                      fillColor: AppTheme.backgroundColor,
                      prefixIcon: const Icon(Icons.settings, color: AppTheme.primaryColor, size: 18),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Note: Leave API Key blank to operate in local Simulation (Mock) Mode.',
                    style: TextStyle(fontSize: 10, color: AppTheme.textLightColor, fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _saveApiSettings,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('SAVE CONFIGURATION', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DrugSense Copilot',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
            ),
            Text(
              'AI Bioinformatics Assistant',
              style: TextStyle(fontSize: 10, color: AppTheme.textMediumColor),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppTheme.textMediumColor, size: 22),
            tooltip: 'Saved Chat History',
            onPressed: _showSavedHistoryModal,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppTheme.textMediumColor, size: 22),
            tooltip: 'API Configuration',
            onPressed: _showSettingsModal,
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. MESSAGES LIST
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['role'] == 'user';
                return _buildMessageBubble(message['content'] ?? '', isUser);
              },
            ),
          ),

          // 2. TYPING INDICATOR
          if (_isLoading) _buildTypingIndicator(),

          // 3. PRESET CHIP SUGGESTIONS
          _buildSuggestionChips(),

          // 4. CHAT INPUT SECTION
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String content, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.primaryColor : AppTheme.secondaryBackground,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
            bottomRight: isUser ? Radius.zero : const Radius.circular(16),
          ),
          border: isUser ? null : Border.all(color: Colors.black12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: _buildRichText(content, isUser ? Colors.white : AppTheme.textDarkColor),
      ),
    );
  }

  Widget _buildRichText(String text, Color baseColor) {
    // Basic Markdown formatting helper for bold (**text**) and code blocks
    final List<InlineSpan> spans = [];
    final regExp = RegExp(r'(\*\*.*?\*\*|`.*?`|\$\$.*?\$\$|\$.*?\$)');
    final matches = regExp.allMatches(text);

    int start = 0;
    for (final match in matches) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }

      final matchedText = match.group(0)!;
      if (matchedText.startsWith('**') && matchedText.endsWith('**')) {
        spans.add(TextSpan(
          text: matchedText.substring(2, matchedText.length - 2),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ));
      } else if (matchedText.startsWith('`') && matchedText.endsWith('`')) {
        spans.add(TextSpan(
          text: matchedText.substring(1, matchedText.length - 1),
          style: TextStyle(
            fontFamily: 'monospace',
            backgroundColor: baseColor == Colors.white ? Colors.white24 : Colors.black12,
            fontSize: 12,
          ),
        ));
      } else if (matchedText.startsWith('\$') && matchedText.endsWith('\$')) {
        // Simple LaTeX notation mapping
        final content = matchedText.replaceAll('\$', '');
        spans.add(TextSpan(
          text: content,
          style: const TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
        ));
      } else {
        spans.add(TextSpan(text: matchedText));
      }
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: baseColor,
          fontSize: 13,
          height: 1.4,
          fontFamily: 'system-ui',
        ),
        children: spans,
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 16, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
            ),
            SizedBox(width: 10),
            Text(
              'Copilot is typing...',
              style: TextStyle(fontSize: 11, color: AppTheme.textMediumColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChips() {
    final suggestions = [
      'Explain Kd Affinity Scale',
      'What is cLogP parameter?',
      'Analyze my last simulation',
      'Explain AI Models metrics',
    ];

    return Container(
      height: 38,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final query = suggestions[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ActionChip(
              label: Text(
                query,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
              ),
              backgroundColor: AppTheme.softMintColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              side: const BorderSide(color: AppTheme.primaryColor, width: 0.5),
              onPressed: () {
                _sendMessage(query);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 18),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        border: const Border(top: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _messageController,
              style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
              textInputAction: TextInputAction.send,
              onFieldSubmitted: _sendMessage,
              decoration: InputDecoration(
                hintText: 'Query chemical parameters or analysis...',
                hintStyle: const TextStyle(color: AppTheme.textLightColor, fontSize: 13),
                filled: true,
                fillColor: AppTheme.backgroundColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppTheme.primaryColor),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            icon: const Icon(Icons.send, color: Colors.white, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.all(12),
            ),
            onPressed: () {
              _sendMessage(_messageController.text);
            },
          ),
        ],
      ),
    );
  }
}
