//importar a biblioteca do clou firestore(banco de dados em tempo real)
import 'package:cloud_firestore/cloud_firestore.dart';

//importa o nucleo de inicialização do firebase
import 'package:firebase_core/firebase_core.dart';

//importar a biblioteca de componentes visuais
import 'package:flutter/material.dart';


//importar as chaves de configurações geradas pelo comando flutterfire com o firebase

//a função tem que ser assincrona (async) para guardar a conexão co o Firebase
import 'firebase_options.dart';


//função principal: ponto de entrada onde a execução dp aplicativo começa
void main() async{

  //garante que o motor grafico do flutter esteja pronto antes de chamar o codigo nativo/nuvem
  WidgetsFlutterBinding.ensureInitialized();

  //inicializa a conexão com o firebase usando as configuraçõs da plataforma atual
  //(web | android| windows) ou (macos | ios)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );


  //Inicio o motor do flutter e desenha as widgets raiz da tela
  runApp(const ChatTurmaApp()); 
}

//Widgets raiz da aplicação (StatelessWidget porque as suas configurações globais não mudam)
class ChatTurmaApp extends StatelessWidget {
  //construtor padrão com chave indeticadora opcional(super.key)
  const ChatTurmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    //MaterialApp confirma
    return MaterialApp(
      //titulo do aplicativo
      title: 'chat da turma',

      //romve a faiza vermelha de DEBUG da tela
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      //define qual sera a primeira tela ao abrir o aplicativo
      home: const TelaLogin(),
    );
  }
}

//Tela Login
//StatefullWidget porque a tela necessita ser gerenciada - "texto digitado pelo usuario"

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  //cria a instancia do estado mutavel da tela
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  //Controlador que captura e manipula o que o usuario digita no campo nome
  final _nomeController = TextEditingController();

  //Método acionado ao clicar o botão 'Entrar na Sala' ou apertar "ENTER"
  void _entrarNoChat() {
    //Lê o texto digitado e remove espaços em branco no inicio ou/e no fim
    final nome = _nomeController.text.trim();

    //Validação impede que o aluno entre sem digitar um nome
    if (nome.isEmpty) {
      //Exibe uma barra de aviso temporária
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por gentileza, digite o seu nome para entrar!'),
        ),
      );
      //interrompe a execução do metodo aqui
      return;
    }
    //troca a tela atual pela 'TelaChat' (pushReplacement impede voltar para o login pleo botão'voltar')
    Navigator.pushReplacement(
      context,
      //constroi a rota para a proxima tela enviando o nome como parametro
      MaterialPageRoute(builder: (context) => TelaChat(usuarioAtual: nome)),
    );
  }

  @override
  //Meotodo chamado automaticamente quando a tela é 'destruida/fechada'
  void dispose() {
    //Libera a memoria ocupada pelo controlador de texto (OBS: 'boas praticas -- OBRIGATORIAS')
    _nomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.forum_rounded, size: 80, color: Colors.indigo),

                const SizedBox(height: 16),

                const Text(
                  'Chat Turma',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Digite seu nome para entrar na sala de bate-papo',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),

                const SizedBox(height: 32),

                TextField(
                  controller: _nomeController,
                  decoration: const InputDecoration(
                    labelText: 'seu Nome',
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
                    label: const Text('Entrar na sala'),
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

//Tela de Bate-papo "Tela chat"
class TelaChat extends StatefulWidget {
  //Variavel final que recebe e guarda o nome do usuario vindo da "TelaLogin"
  final String usuarioAtual;

  //contrutor exigindo o parametro obrigatorio(required)
  //usuarioAtual
  const TelaChat({super.key, required this.usuarioAtual});

  @override
  State<StatefulWidget> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  //Controlador para o campo de digitação da mensagem no rodapé
  final _mensagemController = TextEditingController();
  //lista "simulada em memoria contando mapas(chave:valor) para testar o layout antes da integração com "firebase" "
  final _mensagens = [
    {
      'autor': 'Professor',
      'texto': 'Bem-vindo ao chat de turma TII13 testem o envio de mensagem',
      'hora': '08-00',
    },
    {
      'autor': 'Emillio',
      'texto': 'Bom dia pro, a interface esta funcionando',
      'hora': '08-05',
    },
  ];

  //Metodo responsavel por adicionar uma mensagem a lista
  void _enviarMensagem() {
    //captura o texto digitado removendo espaçoes nas pontas
    final texto = _mensagemController.text.trim();

    //se estiver vazio, não faz nada
    if (texto.isEmpty) return;

    //captura o horario atual do sistema operacional(hora e minuto)
    final agora = TimeOfDay.now();

    //formata para sempre ter 2 digitos (ex: 09:05 em vez de "9:5") usando padLeft

    final horaFormatada =
        '${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}';

    //setState avisa o flutter que os dados mudaram e que a tela precisa ser redesenhada
    setState(() {
      //adiciona o novo mapa de mensagem ao final da lista
      _mensagens.add({
        //widget.usuarioAtual acessa a varialvel definida na classe 'TelaChat' acima
        'autor': widget.usuarioAtual,
        'texto': texto,
        'hora': horaFormatada,
      });
    });

    //Limpar o campo de texto após o envio
    _mensagemController.clear();
  }

  //Metodo para desconectar e voltar para a tela de identificação  "TelaLogin"
  void _sair() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const TelaLogin()),
    );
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
            const Text('Sala geral', style: TextStyle(fontSize: 18)),
            Text(
              'Conectando como ${widget.usuarioAtual}',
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
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _mensagens.length,
              itemBuilder: (context, index) {
                final msg = _mensagens[index];
                final ehMinha = msg['autor'] == widget.usuarioAtual;

                return Align(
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
                              msg['autor'] ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Colors.indigo.shade900,
                              ),
                            ),
                          ),
                        Text(
                          msg['texto'] ?? '',
                          style: TextStyle(
                            color: ehMinha ? Colors.white : Colors.black87,
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 4),
                        Text(
                          msg['hora'] ?? '',
                          style: TextStyle(
                            fontSize: 10,
                            color: ehMinha ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          //Barra de digitação do usuario
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              //adiciona uma sombra sauve na parte superior da barra para separá-la da lista
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            //SafeArea garante que o campo não fique escondido atrás de barras de navegação do celular
            child: SafeArea(
              child: Row(
                children: [
                  //Expanded faz o campo de texto ocupar toda a largura disponivel ao lado do botão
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

                        //Deixa o campo em formato de pilula (bordas arredondadas) e sem linha de contorno
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),

                      //ENvia a mensagem ao apertar Enter
                      onSubmitted: (_) => _enviarMensagem(),
                    ),
                  ),
                  //Botão circular azul com icone de avião de papel 'Enviar'
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.indigo,
                    child: IconButton(
                      onPressed: _enviarMensagem,
                      icon: const Icon(Icons.send, color: Colors.white,)),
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
