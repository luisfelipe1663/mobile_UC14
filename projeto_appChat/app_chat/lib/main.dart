// Importa a biblioteca do Cloud Firestore (banco de dados em tempo real)
import 'package:cloud_firestore/cloud_firestore.dart';
// Importa o núcleo de inicialização do Firebase
import 'package:firebase_core/firebase_core.dart';
// Importa os componentes visuais do Material Design
import 'package:flutter/material.dart';

// Importa as chaves de configuração geradas pelo comando flutterfire configure
import 'firebase_options.dart';

// Função principal agora é assíncrona (async) para aguardar a conexão com o Firebase
void main() async {
  // Garante que o motor gráfico do Flutter esteja pronto antes de chamar código nativo/nuvem
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa a conexão com o Firebase usando as configurações da plataforma atual (Web/Android/Windows)
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Inicia o aplicativo
  runApp(const ChatTurmaApp());
}

class ChatTurmaApp extends StatelessWidget {
  const ChatTurmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat da Turma',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const TelaLogin(),
    );
  }
}

// ==========================================
// 1. TELA DE ENTRADA (IDENTIFICAÇÃO SIMPLES)
// ==========================================
class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _nomeController = TextEditingController();

  void _entrarNoChat() {
    final nome = _nomeController.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, digite seu nome para entrar.'),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => TelaChat(usuarioAtual: nome)),
    );
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.forum_rounded, size: 80, color: Colors.indigo),
                const SizedBox(height: 16),
                const Text(
                  'Chat da Turma',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Digite seu nome para entrar na sala de bate-papo',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _nomeController,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _entrarNoChat(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _entrarNoChat,
                    icon: const Icon(Icons.login),
                    label: const Text('Entrar na Sala'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. TELA DE BATE-PAPO EM TEMPO REAL (FIRESTORE)
// ==========================================
class TelaChat extends StatefulWidget {
  final String usuarioAtual;

  const TelaChat({super.key, required this.usuarioAtual});

  @override
  State<TelaChat> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  final _mensagemController = TextEditingController();

  // Cria uma referência direta para a coleção 'mensagens' no banco de dados Firestore
  final _colecaoMensagens = FirebaseFirestore.instance.collection('mensagens');

  // CREATE: Método assíncrono que envia a mensagem para a nuvem
  Future<void> _enviarMensagem() async {
    final texto = _mensagemController.text.trim();
    if (texto.isEmpty) return;

    // Limpa o campo imediatamente para dar sensação de rapidez ao usuário
    _mensagemController.clear();

    try {
      // Adiciona um novo documento com ID automático dentro da coleção 'mensagens'
      await _colecaoMensagens.add({
        'autor': widget.usuarioAtual,
        'texto': texto,
        // Usa o relógio oficial do servidor do Google para evitar conflito de horário entre PCs
        'criadoEm': FieldValue.serverTimestamp(),
      });
    } catch (erro) {
      // Verifica se a tela ainda está aberta antes de mostrar o erro
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao enviar mensagem: $erro')));
    }
  }

  // DELETE: Exclui um documento específico do Firestore pelo seu ID único
  Future<void> _apagarMensagem(String docId) async {
    try {
      await _colecaoMensagens.doc(docId).delete();
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao apagar: $erro')));
    }
  }

  void _sair() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TelaLogin()),
    );
  }

  // Converte o objeto Timestamp do Firebase em texto formatado "HH:mm"
  String _formatarHora(Timestamp? timestamp) {
    // Enquanto o servidor ainda está gravando o horário, exibe "Enviando..."
    if (timestamp == null) return 'Enviando...';
    // Converte o Timestamp da nuvem para o formato DateTime local do dispositivo
    final data = timestamp.toDate();
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');
    return '$hora:$minuto';
  }

  @override
  void dispose() {
    _mensagemController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sala Geral (Ao Vivo)', style: TextStyle(fontSize: 18)),
            Text(
              'Conectado como ${widget.usuarioAtual}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: _sair,
          ),
        ],
      ),
      body: Column(
        children: [
          // READ: StreamBuilder escuta continuamente qualquer alteração no banco de dados
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Busca os documentos ordenados da mensagem mais nova para a mais antiga
              stream: _colecaoMensagens
                  .orderBy('criadoEm', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                // 1. Estado de carregamento inicial
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // 2. Tratamento caso ocorra erro de permissão ou rede
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Erro ao carregar mensagens do servidor.'),
                  );
                }

                // 3. Extrai a lista de documentos retornados pelo Firestore
                final docs = snapshot.data?.docs ?? [];

                // 4. Mensagem amigável quando o banco ainda está vazio
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('Nenhuma mensagem ainda. Seja o primeiro!'),
                  );
                }

                // 5. Constrói a lista de balões na tela
                return ListView.builder(
                  // reverse: true faz a lista começar de baixo para cima (comportamento padrão de chat)
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    // Pega o documento atual
                    final doc = docs[index];
                    // Converte os dados do documento em um Mapa (chave: valor)
                    final dados = doc.data() as Map<String, dynamic>;

                    final autor = dados['autor'] ?? 'Anônimo';
                    final texto = dados['texto'] ?? '';
                    final criadoEm = dados['criadoEm'] as Timestamp?;
                    final ehMinha = autor == widget.usuarioAtual;

                    // GestureDetector detecta toque longo (segurar o clique) para apagar a mensagem
                    return GestureDetector(
                      // Só permite apagar se a mensagem pertencer ao usuário atual
                      onLongPress: ehMinha
                          ? () => _apagarMensagem(doc.id)
                          : null,
                      child: Align(
                        alignment: ehMinha
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: ehMinha
                                ? Colors.indigo.shade600
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(ehMinha ? 16 : 0),
                              bottomRight: Radius.circular(ehMinha ? 0 : 16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: ehMinha
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              if (!ehMinha)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    autor,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.indigo.shade900,
                                    ),
                                  ),
                                ),
                              Text(
                                texto,
                                style: TextStyle(
                                  color: ehMinha
                                      ? Colors.white
                                      : Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatarHora(criadoEm),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: ehMinha
                                      ? Colors.white70
                                      : Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // BARRA INFERIOR DE DIGITAÇÃO
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _mensagemController,
                      decoration: InputDecoration(
                        hintText: 'Digite uma mensagem...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _enviarMensagem(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.indigo,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _enviarMensagem,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
