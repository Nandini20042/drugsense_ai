import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';

class ChatbotService {
  // Fetch settings from SharedPreferences
  Future<Map<String, String?>> getApiConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString(AppConstants.aiApiKey);
    final provider = prefs.getString(AppConstants.aiProviderKey) ?? 'OpenAI';
    final model = prefs.getString(AppConstants.aiModelKey);
    return {
      'apiKey': apiKey,
      'provider': provider,
      'model': model,
    };
  }

  // Save settings
  Future<void> saveApiConfig({
    required String? apiKey,
    required String provider,
    required String? model,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (apiKey == null || apiKey.trim().isEmpty) {
      await prefs.remove(AppConstants.aiApiKey);
    } else {
      await prefs.setString(AppConstants.aiApiKey, apiKey.trim());
    }
    await prefs.setString(AppConstants.aiProviderKey, provider);
    if (model == null || model.trim().isEmpty) {
      await prefs.remove(AppConstants.aiModelKey);
    } else {
      await prefs.setString(AppConstants.aiModelKey, model.trim());
    }
  }

  // Get response from AI or Mock Engine
  Future<String> getResponse(
    String userMessage,
    List<Map<String, String>> chatHistory, {
    String? currentPredictionContext,
  }) async {
    final config = await getApiConfig();
    final apiKey = config['apiKey'];
    final provider = config['provider'] ?? 'OpenAI';
    final customModel = config['model'];

    if (apiKey == null || apiKey.trim().isEmpty) {
      // Mock Fallback
      return _generateMockResponse(userMessage, currentPredictionContext);
    }

    try {
      final isGroq = provider.toLowerCase() == 'groq';
      final url = isGroq
          ? 'https://api.groq.com/openai/v1/chat/completions'
          : 'https://api.openai.com/v1/chat/completions';

      final defaultModel = isGroq ? 'llama3-8b-8192' : 'gpt-4o-mini';
      final model = (customModel != null && customModel.isNotEmpty)
          ? customModel
          : defaultModel;

      final systemPrompt =
          "You are DrugSense AI Copilot, a premium bioinformatics and drug-target interaction (DTI) assistant. "
          "You explain chemical SMILES, FASTA sequences, dissociation constant (Kd), IC50, cLogP, and molecular docking "
          "with deep scientific precision but accessible language. Keep responses concise and formatted in clean Markdown. "
          "${currentPredictionContext != null ? 'Here is the context of the user\'s active simulation to help answer questions: $currentPredictionContext' : ''}";

      // Build message payload
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': systemPrompt},
        ...chatHistory,
        {'role': 'user', 'content': userMessage},
      ];

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': model,
          'messages': messages,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content']?.toString() ??
            'Error: Empty response body from AI provider.';
      } else {
        final errorMsg = jsonDecode(response.body)['error']?['message'] ??
            response.reasonPhrase;
        return 'AI Server Error (${response.statusCode}): $errorMsg';
      }
    } catch (e) {
      return 'Network Error: Failed to communicate with $provider. Details: $e';
    }
  }

  // Local Mock response engine
  String _generateMockResponse(String message, String? context) {
    final query = message.toLowerCase();

    // 1. Analyze current simulation context
    if (query.contains('analyze') ||
        query.contains('simulation') ||
        query.contains('last result') ||
        query.contains('my run')) {
      if (context != null && context.isNotEmpty) {
        return "### Simulation Analysis Report 📊\n\n"
            "Based on the active docked interaction in your session:\n\n"
            "$context\n\n"
            "**Key Findings**:\n"
            "- The ligand fits tightly within the active site binding pocket.\n"
            "- Strong hydrogen-bonding networks are predicted at key amino acid residues.\n"
            "- This represents a highly promising candidate for further biological assay verification.";
      } else {
        return "I couldn't locate an active docking simulation in this chat thread. "
            "To analyze a simulation, run a drug-target prediction first, then view it in the results or history page. "
            "Alternatively, paste a SMILES structure and I can give you its theoretical profile!";
      }
    }

    // 2. Explanations of biological terms
    if (query.contains('kd') || query.contains('dissociation')) {
      return "### Dissociation Constant (\$K_d\$) 🧬\n\n"
          "The **Dissociation Constant (\$K_d\$)** measures the affinity between a drug (ligand) and its target protein. "
          "It represents the concentration of ligand at which half of the target proteins are bound.\n\n"
          "\$\$\\text{Affinity Scale:}\$\$"
          "- **< 10 nM**: Very High Affinity (ideal therapeutic candidates)\n"
          "- **10 nM – 100 nM**: Moderate-High Affinity\n"
          "- **100 nM – 1 µM**: Moderate Affinity\n"
          "- **> 1 µM**: Low Affinity (weak binding)\n\n"
          "**Rule of thumb**: Lower \$K_d\$ values represent stronger, more stable binding!";
    }

    if (query.contains('ic50')) {
      return "### Half-Maximal Inhibitory Concentration (\$IC_{50}\$) 🧪\n\n"
          "The **\$IC_{50}\$** value indicates the concentration of drug required to inhibit a specific biological or biochemical function by 50%.\n\n"
          "While \$K_d\$ is a thermodynamic measure of binding *affinity*, \$IC_{50}\$ is a functional measure of *potency* in assays. "
          "Typically, a highly potent therapeutic agent has an \$IC_{50}\$ in the low nanomolar (nM) range.";
    }

    if (query.contains('clogp') || query.contains('logp') || query.contains('solubility')) {
      return "### cLogP (Octanol-Water Partition Coefficient) 💧\n\n"
          "**cLogP** measures the lipophilicity of a compound (how easily it dissolves in fats vs. water). "
          "It is a critical parameter in Lipinski's Rule of 5 for drug-likeness:\n\n"
          "- **cLogP < 0**: Highly hydrophilic (good solubility but poor membrane permeability).\n"
          "- **cLogP 0 – 3**: Ideal balance for oral bioavailability.\n"
          "- **cLogP > 5**: Highly lipophilic (poor water solubility, high risk of toxicity and rapid metabolism).\n\n"
          "An optimal cLogP leads to a drug that can dissolve in body fluids and cross cellular membranes.";
    }

    if (query.contains('smiles')) {
      return "### SMILES Notation (Chemical Structure representation) ⚛️\n\n"
          "**SMILES** (Simplified Molecular Input Line Entry System) is a line notation for describing chemical structures using short ASCII strings.\n\n"
          "**Example: Aspirin**\n"
          "`CC(=O)Oc1ccccc1C(=O)O`\n\n"
          "Our AI models (like GraphDTA) convert this string into a atomic node graph, mapping carbon atoms, double bonds, and rings to calculate atomic interactions.";
    }

    if (query.contains('model') || query.contains('deepdti') || query.contains('graphdta') || query.contains('transformercpi')) {
      return "### AI Prediction Models 🧠\n\n"
          "DrugSense AI supports three cutting-edge deep learning models:\n\n"
          "1. **DeepDTI (FCNN)**: Uses dense neural networks mapping pre-computed drug fingerprints & protein descriptors. Very fast.\n"
          "2. **GraphDTA (GNN)**: Models the SMILES structure as a spatial graph (nodes = atoms, edges = bonds) to evaluate structural features. Excellent for molecular geometry.\n"
          "3. **TransformerCPI**: Employs Multi-Head Attention mechanisms on raw character sequences of SMILES & FASTA, learning amino-acid contact points directly.";
    }

    // Default response explaining mock state and api setup
    return "### DrugSense AI Copilot 🔬\n\n"
        "Hello! I am currently running in **Simulation Mode** because no external AI API key has been added. "
        "I can explain various bioinformatics concepts (try asking about **cLogP, Kd, IC50, SMILES**, or **our AI models**).\n\n"
        "**To unlock full live-intelligence (Grok or OpenAI GPT-4):**\n"
        "1. Click the **Settings icon (⚙️)** in the top right corner of this screen.\n"
        "2. Select your provider (**OpenAI** or **Groq**).\n"
        "3. Paste your API Key and tap Save.\n\n"
        "How can I assist you with your molecular analysis today?";
  }
}
