import 'package:dio/dio.dart';

class NcbiService {
  final Dio _dio = Dio();

  // Search NCBI protein database and return a list of summaries
  Future<List<Map<String, String>>> searchProteins(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      // 1. Search UIDs matching the term
      final searchUrl = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi';
      final searchResponse = await _dio.get(
        searchUrl,
        queryParameters: {
          'db': 'protein',
          'term': query.trim(),
          'retmode': 'json',
          'retmax': '8', // Limit results to 8 entries
        },
      );

      if (searchResponse.statusCode != 200 || searchResponse.data == null) {
        throw Exception('Failed to search NCBI database');
      }

      final searchResult = searchResponse.data['esearchresult'];
      if (searchResult == null) return [];

      final List<dynamic>? idList = searchResult['idlist'];
      if (idList == null || idList.isEmpty) return [];

      // 2. Fetch summaries for the matched UIDs
      final ids = idList.join(',');
      final summaryUrl = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi';
      final summaryResponse = await _dio.get(
        summaryUrl,
        queryParameters: {
          'db': 'protein',
          'id': ids,
          'retmode': 'json',
        },
      );

      if (summaryResponse.statusCode != 200 || summaryResponse.data == null) {
        throw Exception('Failed to retrieve NCBI protein summaries');
      }

      final resultData = summaryResponse.data['result'];
      if (resultData == null) return [];

      final List<Map<String, String>> summaries = [];
      for (var id in idList) {
        final entry = resultData[id.toString()];
        if (entry != null) {
          final String title = entry['title'] ?? 'Unknown Protein';
          final String accession = entry['caption'] ?? id.toString();
          final String length = (entry['slen'] ?? '0').toString();
          
          summaries.add({
            'uid': id.toString(),
            'title': title,
            'accession': accession,
            'length': length,
          });
        }
      }

      return summaries;
    } catch (e) {
      print('NCBI Search Error: $e');
      throw Exception('NCBI search failed: ${e.toString()}');
    }
  }

  // Fetch FASTA sequence for a specific protein UID
  Future<String> fetchFastaSequence(String uid) async {
    try {
      final fetchUrl = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi';
      final response = await _dio.get(
        fetchUrl,
        queryParameters: {
          'db': 'protein',
          'id': uid,
          'retmode': 'text',
          'rettype': 'fasta',
        },
      );

      if (response.statusCode != 200 || response.data == null) {
        throw Exception('Failed to download FASTA from NCBI');
      }

      final rawFasta = response.data.toString();
      return cleanFastaSequence(rawFasta);
    } catch (e) {
      print('NCBI FASTA Fetch Error: $e');
      throw Exception('Failed to download target sequence: ${e.toString()}');
    }
  }

  // Clean FASTA headers and whitespace, returning only uppercase peptide characters
  String cleanFastaSequence(String rawFasta) {
    final List<String> lines = rawFasta.trim().split('\n');
    final List<String> peptideLines = [];

    for (var line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      // Skip header line starting with '>'
      if (trimmed.startsWith('>')) continue;
      
      // Keep only standard alphabet characters
      final cleaned = trimmed.replaceAll(RegExp(r'[^a-zA-Z]'), '').toUpperCase();
      peptideLines.add(cleaned);
    }

    return peptideLines.join('');
  }
}
