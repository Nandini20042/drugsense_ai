import 'package:flutter/material.dart';
import '../models/drug_model.dart';
import '../models/protein_model.dart';
import '../services/db_service.dart';
import '../services/ncbi_service.dart';

class DatabaseProvider with ChangeNotifier {
  final DbService _dbService = DbService();
  final NcbiService _ncbiService = NcbiService();

  List<Map<String, String>> _ncbiResults = [];
  bool _isSearchingNcbi = false;
  String? _ncbiErrorMessage;

  List<Map<String, String>> get ncbiResults => _ncbiResults;
  bool get isSearchingNcbi => _isSearchingNcbi;
  String? get ncbiErrorMessage => _ncbiErrorMessage;

  List<DrugModel> _preloadedDrugs = [];
  List<ProteinModel> _preloadedProteins = [];
  List<DrugModel> _customDrugs = [];
  List<ProteinModel> _customProteins = [];

  List<DrugModel> get allDrugs => [..._preloadedDrugs, ..._customDrugs];
  List<ProteinModel> get allProteins => [..._preloadedProteins, ..._customProteins];

  List<DrugModel> get customDrugs => _customDrugs;
  List<ProteinModel> get customProteins => _customProteins;

  DatabaseProvider() {
    _loadPreloadedData();
    _loadCustomData();
  }

  void _loadPreloadedData() {
    _preloadedDrugs = [
      DrugModel(
        id: 'drug_aspirin',
        name: 'Aspirin',
        smiles: 'CC(=O)Oc1ccccc1C(=O)O',
        formula: 'C9H8O4',
        molecularWeight: 180.16,
        clogP: 1.19,
        hBondDonors: 1,
        hBondAcceptors: 4,
        description: 'Common nonsteroidal anti-inflammatory drug (NSAID) used to treat pain, fever, and inflammation. Inhibits cyclooxygenase enzymes.',
      ),
      DrugModel(
        id: 'drug_imatinib',
        name: 'Imatinib (Gleevec)',
        smiles: 'Cc1ccc(cc1Nc2nccc(n2)c3cccnc3)C(=O)Nc4ccc(cc4N5CCN(CC5)C)C',
        formula: 'C29H31N7O',
        molecularWeight: 493.60,
        clogP: 3.32,
        hBondDonors: 2,
        hBondAcceptors: 7,
        description: 'Tyrosine-kinase inhibitor used in the treatment of multiple cancers, most notably Philadelphia chromosome-positive chronic myelogenous leukemia (CML).',
      ),
      DrugModel(
        id: 'drug_remdesivir',
        name: 'Remdesivir',
        smiles: 'CCC(CC)COC(=O)C(C)NP(=O)(OCC1C(C(C(O1)(C#N)C2=CC=C3N2N=CN=C3N)O)O)OC4=CC=CC=C4',
        formula: 'C27H35N6O8P',
        molecularWeight: 602.58,
        clogP: 1.70,
        hBondDonors: 4,
        hBondAcceptors: 10,
        description: 'Broad-spectrum antiviral medication developed by Gilead Sciences. An adenosine analog that interferes with viral RNA polymerase.',
      ),
      DrugModel(
        id: 'drug_metformin',
        name: 'Metformin',
        smiles: 'CN(C)C(=N)N=C(N)N',
        formula: 'C4H11N5',
        molecularWeight: 129.16,
        clogP: -1.20,
        hBondDonors: 4,
        hBondAcceptors: 3,
        description: 'First-line medication for the treatment of type 2 diabetes, particularly in people who are overweight. Activates AMPK path.',
      ),
    ];

    _preloadedProteins = [
      ProteinModel(
        id: 'prot_egfr',
        name: 'EGFR (Epidermal Growth Factor Receptor)',
        uniprotId: 'P00533',
        geneName: 'EGFR',
        organism: 'Homo sapiens (Human)',
        fastaSequence: 'MRPSGTAGAALLALLAALCPASRALEEKKVCQGTSNKLTQLGTFEDHFLSLQRMFNNCEVVLGNLEITYVQRNYDLSFLKTIQEVAGYVLIALNTVERIPLENLQIIRGNMYYENSYALAVLSNYDANKTGLKELPMRNLQEILHGAVRFSNNPALCNVESIQWRDIVSSDFLSNMSMDFQNHLGSCQKCDPSCPNGSCWGAGEENCQKLTKIICAQQCSGRCRGKSPSDCCHNQCAAGCTGPRESDCLVCRKFRDEATCNDTCPPLMLYNPTTYQMDVNPEGKYSFGATCVKKCPRNYVVTDHGSCVRACGADSYEMEEDGVRKCKKCEGPCRKVCNGIGIGEFKDSLSINATNIKHFKNCTSISGDLHILPVAFRGDSFTHTPPLDPQELDILKTVKEITGFLLIQAWPENRTDLHAFENLEIIRGRTKQHGQFSLAVVSLNITSLGLRSLKEISDGDVIISGNKNLCYANTINWKKLFGTSGQKTKIISNRGENSCKATGQVCHALCSPEGCWGPEPRDCVSCRNVSRGRECVDKCNLLEGEPREFVENSECIQCHPECLPQAMNITCTGRGPDNCIQCAHYIDGPHCVKTCPAGVMGENNTLVWKYADAGHVCHLCHPNCTYGCTGPGLEGCPTNGPKIPSIATGMVGALLLLLVVALGIGLFMRRRHIVRKRTLRRLLQERELVEPLTPSGIEPDN',
        molecularWeight: 134.3,
        description: 'Transmembrane receptor protein kinase. Activated by binding of EGF, initiating signaling cascades that lead to cell proliferation.',
      ),
      ProteinModel(
        id: 'prot_cox2',
        name: 'COX-2 (Prostaglandin G/H Synthase 2)',
        uniprotId: 'P35354',
        geneName: 'PTGS2',
        organism: 'Homo sapiens (Human)',
        fastaSequence: 'MLARALLLCAVLALSHTANPCCSHPCQNRGVCMSVGFDQYKCDCTRTGFYGENCSTPEFLTRIKLFLKPTPNTVHYILTHFKGFWNVVNNIPFLRNAIMSYVLTSRSHLIDSPPTYNADYGYKSWEAFSNLSYYTRALPPVPDDCPTPLGVKGKKQLPDSNEIVEKLLLRRKFIPDPQGSNMMFAFFAQHFTHQFFKTDHKRGPGFTRGLGHGVDLNHIYGETLDRQHKLRLFKDGKLKYQVLDGEMYPPSVEEAPVLMHYPRGIPPQSQMAVGQEVFGLLPGLMLYATIWLREHNRVCDLLKAEHPTWGDEQLFQTTRLILIGETIKIVIEEYVQQLSGYFLQLKFDPELLFGVQFQRSDKLVDNLFHCQRIFNKVEKQLPDYRYDILFQSVFFP',
        molecularWeight: 69.0,
        description: 'Converts arachidonic acid to prostaglandin H2. Responsible for production of inflammatory prostaglandins in response to injury or stimuli.',
      ),
      ProteinModel(
        id: 'prot_mpro',
        name: 'SARS-CoV-2 Main Protease (Mpro)',
        uniprotId: 'P0DTD1',
        geneName: 'Mpro',
        organism: 'SARS-CoV-2 (Virus)',
        fastaSequence: 'SGFRKMAFPSGKVEGCMVQVTCGTTTLNGLWLDDVVYCPRHVICTSEDMLNPNYEDLLIRKSNHNFLVQAGNVQLRVIGHSMQNCVLKLKVDTANPKTPKYKFVRIQPGQTFSVLACYNGSPSGVYQCAMRPNFTIKGSFLNGSCGSVGFNIDYDCVSFCYMHHMELPTGVHAGTDLEGNFYGPFVDRQTAQAAGTDTTITVNVLAWLYAAVINGDRWFLNRFTTTLNDFNLVAMKYNYEPLTQDHVDILGPLSAQTGIAVLDMCAALKELLQNGMNGRTILGSTILEDEFTPFDVVRQCSGVTFQ',
        molecularWeight: 33.8,
        description: 'Cleaves the viral polyprotein at 11 sites. Essential for viral replication, making it a primary drug target for antivirals like Paxlovid.',
      ),
      ProteinModel(
        id: 'prot_ampk',
        name: 'AMPK Alpha-1 subunit',
        uniprotId: 'Q13131',
        geneName: 'PRKAA1',
        organism: 'Homo sapiens (Human)',
        fastaSequence: 'MRRLSSWRKMATAEKQKHDGRVKIGHYVLGDTLGVGTFGKVKIGEHQLTGHKVAVKILNRQKIRSLDVVGKIKREIQNLKLFRHPHIIKLYQVISTPSDIFMVMEYVSGGELFDYICKNGRLDEKESRRLFQQILSGVDYCHRHMVVHRDLKPENVLLDAHMNAKIADFGLSNMMSDGEFLRTSCGSPNYAAPEVISGRLYAGPEVDIWSSGVILYALLCGTLPFDDDHVPTLFKKICDGIFYTPQYLNPSVISLLKHMLQVDPMKRATIKDIREHEWFKQDLPKYLFPEDPSYSSTMIDDEALKEVCEKFECSEEEVLSCLYNRNHQDPLAVAYHLIIDNRRIMNEAKDFYLATSPPDSFLDDHHLTRPHPERVPFLVAETPRARHTLDELNPQKSKHQGVRKAKWHLGIRSQSRPNDIMAEVCRAIKQLDYEWKVVNPYYLRVRRKNPVTSTYSKMSLQLYQVDSRTYLLDFRSIDDGIAQ',
        molecularWeight: 64.0,
        description: 'Catalytic subunit of AMP-activated protein kinase (AMPK), an energy sensor protein kinase that plays a key role in regulating cellular energy metabolism.',
      ),
    ];
  }

  void _loadCustomData() {
    _customDrugs = _dbService.getCustomDrugs();
    _customProteins = _dbService.getCustomProteins();
    notifyListeners();
  }

  Future<void> addCustomDrug(DrugModel drug) async {
    await _dbService.saveDrug(drug);
    _customDrugs.add(drug);
    notifyListeners();
  }

  Future<void> addCustomProtein(ProteinModel protein) async {
    await _dbService.saveProtein(protein);
    _customProteins.add(protein);
    notifyListeners();
  }

  // --- NCBI API Integration ---

  Future<void> searchNcbiProteins(String query) async {
    _isSearchingNcbi = true;
    _ncbiErrorMessage = null;
    _ncbiResults = [];
    notifyListeners();

    try {
      _ncbiResults = await _ncbiService.searchProteins(query);
    } catch (e) {
      _ncbiErrorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isSearchingNcbi = false;
      notifyListeners();
    }
  }

  void clearNcbiSearch() {
    _ncbiResults = [];
    _ncbiErrorMessage = null;
    notifyListeners();
  }

  Future<String?> fetchNcbiFasta(String uid) async {
    try {
      return await _ncbiService.fetchFastaSequence(uid);
    } catch (e) {
      _ncbiErrorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }
}
