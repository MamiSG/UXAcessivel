# ♿ UXAcessível – App Mobile Inclusivo para Pessoas com Deficiência Motora  
**Versão 2.2 | Flutter + WCAG 2.1 AA/AAA Compliant**

---

## Sobre o projeto

O **UXAcessível** é um aplicativo experimental desenvolvido como parte do **Trabalho de Conclusão de Curso (TCC)** de **Liz Brito**, no curso de **Engenharia de Software**.  
O projeto tem como objetivo **otimizar a experiência de uso de aplicativos móveis para pessoas com deficiência motora**, especialmente aquelas que dependem de **dispositivos assistivos**, como o **Switch Access** ou o **Voice Control**.

O aplicativo foi projetado e implementado conforme as diretrizes da **WCAG 2.1 (Web Content Accessibility Guidelines)**, garantindo compatibilidade com tecnologias assistivas e promovendo **acessibilidade, autonomia e inclusão digital**.

---

## Funcionalidades principais

- **Modo Acessível (WCAG 2.1 AA/AAA)**
  - Alvos de toque ampliados (≥72dp)
  - Foco visível (contorno amarelo e efeito de destaque)
  - Controle por **varredura automática (Scan Mode)**
  - Compatibilidade com **Switch Access (Android)** e **Voice Control (iOS)**
  - Leitura automática via **Text-to-Speech (TTS)**
  - Feedback háptico (vibração)  
  - Alto contraste e ajuste dinâmico de tamanho de texto  

- **Coleta e Exportação de Dados**
  - Tempo de execução das tarefas  
  - Número de erros de toque  
  - Nível de satisfação do usuário  
  - Exportação em formato **JSON** e **CSV**  

- **Comparação entre interfaces**
  - Modo “Convencional” × Modo “Acessível”
  - Registro automático de desempenho e satisfação  

---

## Metodologia

A pesquisa segue uma abordagem **aplicada e experimental**, baseada em um **estudo de caso único** com um participante com **tetraplegia (Neto Trindade)**.  
O experimento avaliou o impacto das adaptações de acessibilidade sobre:

| Critério | Indicador |
|-----------|------------|
| Eficiência | Tempo de execução da tarefa |
| Eficácia | Número de erros de toque |
| Satisfação | Avaliação subjetiva (escala Likert 1–5) |

O participante usou o **QuadStick**, um controle adaptado operado por sopro, sucção e movimentos da cabeça, ligado a um computador com um **emulador Android**. Foram **10 rodadas em cada versão** (convencional e acessível), com a tarefa de marcar três itens de uma lista. O próprio app registrou tempo, erros de toque e satisfação.

### Resultados

| Versão | Tempo médio | Erros de toque (média) |
|--------|-------------|------------------------|
| Convencional | 6,6 s | 5,2 |
| Acessível | 3,6 s | 0,3 |

A versão acessível reduziu em **45%** o tempo das tarefas e em **94%** os erros de toque, e recebeu nota máxima de satisfação (5 de 5).

📄 Estudo de caso completo, com prints: https://mamisg.github.io/portfolio/UXAcessivel/index.html

---

## Tecnologias utilizadas

| Tecnologia | Descrição |
|-------------|------------|
| **Flutter 3.x** | Framework multiplataforma da Google |
| **Dart** | Linguagem de programação principal |
| **Shared Preferences** | Armazenamento local de dados |
| **Flutter TTS** | Síntese de voz (leitura de elementos) |
| **Vibration** | Feedback tátil |
| **Intl** | Formatação de datas e textos (pt_BR) |

---

## Versão web (demonstração)

O app também pode ser testado direto no navegador: https://mamisg.github.io/UXAcessivel/

Nela, os dois modos de interface, a varredura automática, o alto contraste e o ajuste de texto funcionam normalmente. Já a **leitura em voz** e a **vibração** são limitadas, por causa do próprio navegador:

- **Vibração:** depende da Vibration API, que funciona basicamente em navegadores Android, como Chrome e Samsung Internet. O Safari e todos os navegadores do iPhone e do iPad não oferecem esse recurso, e computadores normalmente não têm motor de vibração.
- **Leitura em voz:** usa as vozes instaladas no sistema operacional, que variam de aparelho para aparelho (pode não haver voz em português). Além disso, os navegadores só liberam o som depois que a pessoa interage com a página.

Para a experiência completa, como no teste do TCC, use o app no Android.

---

## Instalação e execução

### Pré-requisitos
- Flutter SDK 3.x  
- Android Studio ou VS Code com extensão Flutter  
- Dispositivo Android físico ou emulador  

### Clonando o repositório
```bash
git clone https://github.com/MamiSG/UXAcessivel.git
cd UXAcessivel
```

### Instalando dependências
```bash
flutter pub get
```

### Executando o app
```bash
flutter run
```

### Executar no celular Android
1. Ative o **Modo Desenvolvedor** e a **Depuração USB** no celular.
2. Conecte via cabo USB e autorize o dispositivo.
3. Rode:

```bash
flutter devices
flutter run -d <ID_DO_SEU_DISPOSITIVO>
```

---

## Teste com tecnologias assistivas

### Android
1. Vá em **Configurações → Acessibilidade → Switch Access**.
2. Ative o recurso e configure um botão de seleção (volume ou externo).
3. Execute o UXAcessível e observe o foco de varredura automática.

### iOS
1. Vá em **Ajustes → Acessibilidade → Controle por Voz (Voice Control)**.
2. Use comandos de voz como “tocar botão Marcar” ou “rolar para baixo”.

---

## Diretrizes de acessibilidade aplicadas (WCAG 2.1)

| Diretriz | Nível | Implementação |
|----------|-------|---------------|
| 2.1.1 Keyboard | A | Navegação por foco e varredura automática |
| 2.2.2 Pause, Stop, Hide | A | Botão de pausa da varredura |
| 2.5.3 Label in Name | A | Etiquetas semânticas compatíveis com leitores de tela |
| 1.4.3 Contrast | AA | Alto contraste 7:1 |
| 2.4.7 Focus Visible | AA | Foco com borda amarela e realce |
| 2.5.5 Target Size | AAA | Botões ≥ 72dp |

---

## Estrutura do projeto

```
lib/
 └── main.dart        # Código do app (telas, modos de interface e coleta de métricas)
android/ ios/ web/    # Configurações de cada plataforma geradas pelo Flutter
linux/ macos/ windows/
test/                 # Testes
pubspec.yaml          # Dependências do projeto
```

---

## Licença

Este projeto é de uso acadêmico, criado como parte do Trabalho de Conclusão de Curso (TCC) de Liz Brito, sob o título:

> *"Otimização da experiência de usuário mobile para pessoas com deficiência motora: um estudo de interfaces adaptadas a dispositivos assistivos."*

© 2025 – Liz Brito. Todos os direitos reservados.
Uso livre para fins educacionais e de pesquisa, mediante citação da autora.

---

## Referências

- W3C – World Wide Web Consortium. *Web Content Accessibility Guidelines (WCAG) 2.1*. 2018.
- NIELSEN, Jakob. *Usability Engineering*. Morgan Kaufmann, 1993.
- ISO 9241-11. *Ergonomics of Human-System Interaction – Part 11: Usability*. Geneva: ISO, 2018.
- GIL, Antônio Carlos. *Métodos e técnicas de pesquisa social*. São Paulo: Atlas, 2019.
- PRODANOV, Cleber; FREITAS, Ernani. *Metodologia do trabalho científico*. Feevale, 2013.

---

## Contato

- **Desenvolvido por:** Liz Brito
- **E-mail:** sgmami37@gmail.com
- **GitHub:** https://github.com/MamiSG
- **Portfólio:** https://mamisg.github.io/portfolio/UXAcessivel/index.html
