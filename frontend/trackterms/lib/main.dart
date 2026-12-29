import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const TrackTermsApp());
}

class TrackTermsApp extends StatefulWidget {
  const TrackTermsApp({super.key});

  @override
  State<TrackTermsApp> createState() =>
      _TrackTermsAppState();
}

class _TrackTermsAppState
    extends State<TrackTermsApp> {

  bool isDarkMode = false;

  @override
  Widget build(BuildContext context) {

    return MaterialApp(

      debugShowCheckedModeBanner: false,

      title: "TrackTerms",

      themeMode:
          isDarkMode
              ? ThemeMode.dark
              : ThemeMode.light,

      darkTheme: ThemeData.dark(),

      theme: ThemeData(

        scaffoldBackgroundColor:
            const Color(0xFFF5F7FA),

        fontFamily: 'Roboto',

        appBarTheme: const AppBarTheme(

          backgroundColor:
              Color(0xFF1565C0),

          elevation: 0,

          centerTitle: true,
        ),
      ),

      home: HomeScreen(

        isDarkMode: isDarkMode,

        onThemeToggle: () {

          setState(() {

            isDarkMode = !isDarkMode;
          });
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {

  final bool isDarkMode;

  final VoidCallback onThemeToggle;

  const HomeScreen({

    super.key,

    required this.isDarkMode,

    required this.onThemeToggle,
  });

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState
    extends State<HomeScreen> {

  String summary = "";

  List history = [];

  List filteredHistory = [];

  List changes = [];

  bool isLoading = false;

  int currentIndex = 0;

  TextEditingController
  searchController =
      TextEditingController();

  Future<void> uploadPDF() async {

    FilePickerResult? result =
        await FilePicker.pickFiles(

      type: FileType.custom,

      allowedExtensions: ['pdf'],
    );

    if (result != null) {

      setState(() {

        isLoading = true;
      });

      try {

        String filePath =
            result.files.single.path!;

        var request =
            http.MultipartRequest(

          'POST',

          Uri.parse(
            'https://trackterms.onrender.com/upload',
          ),
        );

        request.files.add(

          await http.MultipartFile.fromPath(
            'file',
            filePath,
          ),
        );

        var response =
            await request.send();

        var responseData =
            await response.stream
                .bytesToString();

        var jsonData =
            jsonDecode(responseData);

        setState(() {

          summary =
              jsonData["summary"] ?? "";

          changes =
              jsonData["changes"] ?? [];

          isLoading = false;

          currentIndex = 1;
        });

        loadHistory();

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(

            content: Text(
              "PDF uploaded successfully",
            ),

            backgroundColor:
                Colors.green,
          ),
        );
      }

      catch (e) {

        setState(() {

          isLoading = false;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(

            content: Text(
              "Upload failed",
            ),

            backgroundColor:
                Colors.red,
          ),
        );
      }
    }
  }

  Future<void> loadHistory() async {

    var response = await http.get(

      Uri.parse(
        'https://trackterms.onrender.com/history',
      ),
    );

    var data =
        jsonDecode(response.body);

    setState(() {

      history = data;

      filteredHistory = data;
    });
  }

  void searchHistory(String query) {

    setState(() {

      filteredHistory =
          history.where((item) {

        String summary =
            item["summary"]
                .toString()
                .toLowerCase();

        return summary.contains(
          query.toLowerCase(),
        );
      }).toList();
    });
  }

  Future<void> deleteHistoryItem(
    String id,
    int index,
  ) async {

    try {

      var response = await http.delete(

        Uri.parse(
          'https://trackterms.onrender.com/delete/$id',
        ),
      );

      if (response.statusCode == 200) {

        setState(() {

          filteredHistory.removeAt(index);

          history.removeWhere(
            (item) => item["_id"] == id,
          );
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(

            content: Text(
              "History deleted successfully",
            ),

            backgroundColor: Colors.green,
          ),
        );
      }

      else {

        ScaffoldMessenger.of(context)
            .showSnackBar(

          const SnackBar(

            content: Text(
              "Failed to delete history",
            ),

            backgroundColor: Colors.red,
          ),
        );
      }
    }

    catch (e) {

      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(

          content: Text(
            "Error deleting history",
          ),

          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void initState() {

    super.initState();

    loadHistory();
  }

  Widget buildCard({
    required Widget child,
  }) {

    return AnimatedContainer(

      duration: const Duration(
        milliseconds: 400,
      ),

      margin: const EdgeInsets.all(16),

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(

        color: Theme.of(context)
            .cardColor,

        borderRadius:
            BorderRadius.circular(20),

        boxShadow: [

          BoxShadow(

            color:
                Colors.black.withOpacity(
              0.05,
            ),

            blurRadius: 10,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: child,
    );
  }

  Widget statisticsSection() {

    return buildCard(

      child: Row(

        mainAxisAlignment:
            MainAxisAlignment.spaceAround,

        children: [

          Column(

            children: [

              const Icon(
                Icons.upload_file,
                size: 35,
                color: Color(0xFF1565C0),
              ),

              const SizedBox(height: 10),

              Text(
                history.length.toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const Text("Uploads"),
            ],
          ),

          Column(

            children: [

              const Icon(
                Icons.compare_arrows,
                size: 35,
                color: Color(0xFF1565C0),
              ),

              const SizedBox(height: 10),

              Text(
                changes.length.toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const Text("Changes"),
            ],
          ),
        ],
      ),
    );
  }

  Widget homePage() {

    return RefreshIndicator(

      onRefresh: loadHistory,

      child: ListView(

        children: [

          statisticsSection(),

          buildCard(

            child: Column(

              children: [

                AnimatedContainer(

                  duration: const Duration(
                    milliseconds: 500,
                  ),

                  padding:
                      const EdgeInsets.all(
                    20,
                  ),

                  decoration:
                      const BoxDecoration(

                    color:
                        Color(0xFFE3F2FD),

                    shape:
                        BoxShape.circle,
                  ),

                  child: const Icon(

                    Icons.policy,

                    size: 70,

                    color:
                        Color(0xFF1565C0),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(

                  "AI Terms and Conditions Summariser and Tracker",

                  textAlign: TextAlign.center,

                  style: TextStyle(

                    fontSize: 22,

                    fontWeight:
                        FontWeight.bold,

                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(

                  "Upload Terms & Conditions PDFs to summarise and track policy changes instantly.",

                  textAlign:
                      TextAlign.center,
                ),

                const SizedBox(height: 25),

                SizedBox(

                  width: double.infinity,

                  child: ElevatedButton(

                    onPressed:
                        uploadPDF,

                    child: const Text(
                      "Upload Terms PDF",
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (isLoading)

            buildCard(

              child: Column(

                children: const [

                  CircularProgressIndicator(),

                  SizedBox(height: 15),

                  Text(
                    "Analyzing terms...",
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget summaryPage() {

    return SingleChildScrollView(

      child: buildCard(

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            const Center(

              child: Text(

                "AI Policy Summary",

                textAlign: TextAlign.center,

                style: TextStyle(

                  fontSize: 24,

                  fontWeight:
                      FontWeight.bold,

                  height: 1.2,
                ),
              ),
            ),

            const SizedBox(height: 20),

            summary.isEmpty

                ? const Center(

                    child: Text(

                      "Upload a PDF to generate summary",

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        height: 1.5,
                      ),
                    ),
                  )

                : Text(

                    summary,

                    style: const TextStyle(
                      height: 1.5,
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget changesPage() {

    return SingleChildScrollView(

      child: buildCard(

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            const Center(

              child: Text(

                "Detected Changes",

                style: TextStyle(

                  fontSize: 22,

                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 20),

            changes.isEmpty

                ? Column(

                    children: [

                      Container(

                        padding:
                            const EdgeInsets.all(
                          20,
                        ),

                        decoration:
                            BoxDecoration(

                          color: Colors
                              .green
                              .shade50,

                          shape:
                              BoxShape.circle,
                        ),

                        child: const Icon(

                          Icons.check_circle,

                          size: 60,

                          color: Colors.green,
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      const Center(

                        child: Text(

                          "No Changes Found",

                          textAlign:
                              TextAlign.center,

                          style: TextStyle(

                            fontSize: 20,

                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      const Text(

                        "The uploaded policy matches the previous version.",

                        textAlign:
                            TextAlign.center,

                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  )

                : Column(

                    children:
                        changes.map<Widget>(
                      (change) {

                        bool isAdded =
                            change["type"] ==
                                "added";

                        return AnimatedContainer(

                          duration:
                              const Duration(
                            milliseconds: 300,
                          ),

                          margin:
                              const EdgeInsets.only(
                            bottom: 12,
                          ),

                          padding:
                              const EdgeInsets.all(
                            14,
                          ),

                          decoration:
                              BoxDecoration(

                            color: isAdded

                                ? const Color(
                                    0xFFC8E6C9,
                                  )

                                : const Color(
                                    0xFFFFCDD2,
                                  ),

                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),
                          ),

                          child: Column(

                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,

                            children: [

                              Row(

                                children: [

                                  Icon(

                                    isAdded
                                        ? Icons.add_circle
                                        : Icons.remove_circle,

                                    size: 20,

                                    color: isAdded
                                        ? Colors.green.shade900
                                        : Colors.red.shade900,
                                  ),

                                  const SizedBox(width: 8),

                                  Text(

                                    isAdded
                                        ? "Added"
                                        : "Removed",

                                    style: TextStyle(

                                      fontWeight:
                                          FontWeight.bold,

                                      fontSize: 16,

                                      color: isAdded
                                          ? Colors.green.shade900
                                          : Colors.red.shade900,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),

                              Text(

                                change["text"] ?? "",

                                style: const TextStyle(
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ).toList(),
                  ),
          ],
        ),
      ),
    );
  }

  Widget historyPage() {

    return RefreshIndicator(

      onRefresh: loadHistory,

      child: ListView(

        children: [

          Padding(

            padding:
                const EdgeInsets.all(16),

            child: TextField(

              controller:
                  searchController,

              onChanged:
                  searchHistory,

              decoration:
                  InputDecoration(

                hintText:
                    "Search history...",

                prefixIcon:
                    const Icon(Icons.search),

                border:
                    OutlineInputBorder(

                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),
            ),
          ),

          filteredHistory.isEmpty

              ? buildCard(

                  child: Column(

                    children: [

                      Container(

                        padding:
                            const EdgeInsets.all(
                          20,
                        ),

                        decoration:
                            BoxDecoration(

                          color: Colors
                              .blue
                              .shade50,

                          shape:
                              BoxShape.circle,
                        ),

                        child: const Icon(

                          Icons.folder_open,

                          size: 60,

                          color:
                              Color(0xFF1565C0),
                        ),
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      const Text(

                        "No Upload History",

                        style: TextStyle(

                          fontSize: 20,

                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      const Text(

                        "Upload your first PDF to begin tracking policy updates.",

                        textAlign:
                            TextAlign.center,

                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                )

              : Column(

                  children:
                      filteredHistory
                          .asMap()
                          .entries
                          .map((entry) {

                    int index =
                        entry.key;

                    var item =
                        entry.value;

                    return InkWell(

                      onTap: () {

                        Navigator.push(

                          context,

                          MaterialPageRoute(

                            builder:
                                (context) {

                              return HistoryDetailPage(
                                item: item,
                              );
                            },
                          ),
                        );
                      },

                      onLongPress: () {

                        deleteHistoryItem(
                          item["_id"],
                          index,
                        );
                      },

                      child: buildCard(

                        child: Column(

                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [

                            Text(

                              item["filename"] ??
                                  "PDF File",

                              style:
                                  const TextStyle(

                                fontWeight:
                                    FontWeight.bold,

                                fontSize: 18,
                              ),
                            ),

                            const SizedBox(
                              height: 10,
                            ),

                            Text(
                              item["uploaded_at"] ??
                                  "",
                            ),

                            const SizedBox(
                              height: 10,
                            ),

                            Text(

                              item["summary"] ??
                                  "",

                              maxLines: 3,

                              overflow:
                                  TextOverflow
                                      .ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    List pages = [

      homePage(),

      summaryPage(),

      changesPage(),

      historyPage(),
    ];

    return Scaffold(

      drawer: Drawer(

        child: ListView(

          padding: EdgeInsets.zero,

          children: [

            DrawerHeader(

              decoration:
                  const BoxDecoration(

                color:
                    Color(0xFF1565C0),
              ),

              child: Column(

                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,

                mainAxisAlignment:
                    MainAxisAlignment.end,

                children: const [

                  Icon(

                    Icons.policy,

                    color: Colors.white,

                    size: 50,
                  ),

                  SizedBox(height: 10),

                  Text(

                    "TrackTerms",

                    style: TextStyle(

                      color: Colors.white,

                      fontSize: 24,

                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 5),

                  Text(

                    "AI Policy Tracker",

                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            ListTile(

              leading:
                  const Icon(Icons.home),

              title:
                  const Text("Home"),

              onTap: () {

                Navigator.pop(context);

                setState(() {

                  currentIndex = 0;
                });
              },
            ),

            ListTile(

              leading:
                  const Icon(Icons.info),

              title:
                  const Text("About"),

              onTap: () {

                Navigator.push(

                  context,

                  MaterialPageRoute(

                    builder: (context) {

                      return const AboutPage();
                    },
                  ),
                );
              },
            ),

            ListTile(

              leading:
                  const Icon(Icons.help),

              title:
                  const Text("Help"),

              onTap: () {

                Navigator.push(

                  context,

                  MaterialPageRoute(

                    builder: (context) {

                      return const HelpPage();
                    },
                  ),
                );
              },
            ),

            SwitchListTile(

              value:
                  widget.isDarkMode,

              onChanged: (value) {

                widget.onThemeToggle();
              },

              secondary:
                  const Icon(
                Icons.dark_mode,
              ),

              title:
                  const Text(
                "Dark Mode",
              ),
            ),

            const Divider(),

            const ListTile(

              leading:
                  Icon(Icons.verified),

              title:
                  Text("Version 1.0.0"),
            ),
          ],
        ),
      ),

      appBar: AppBar(

        title: const Text(
          "TrackTerms",
        ),
      ),

      body: AnimatedSwitcher(

        duration: const Duration(
          milliseconds: 400,
        ),

        child: pages[currentIndex],
      ),

      bottomNavigationBar:
          BottomNavigationBar(

        currentIndex: currentIndex,

        selectedItemColor:
            const Color(0xFF1565C0),

        unselectedItemColor:
            Colors.grey,

        onTap: (index) {

          setState(() {

            currentIndex = index;
          });
        },

        items: const [

          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "Home",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.auto_awesome),
            label: "Summary",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.compare_arrows),
            label: "Changes",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: "History",
          ),
        ],
      ),
    );
  }
}

class HistoryDetailPage
    extends StatelessWidget {

  final Map item;

  const HistoryDetailPage({

    super.key,

    required this.item,
  });

  @override
  Widget build(BuildContext context) {

    List changes =
        item["changes"] ?? [];

    return Scaffold(

      appBar: AppBar(

        title: const Text(
          "History Details",
        ),
      ),

      body: SingleChildScrollView(

        padding:
            const EdgeInsets.all(16),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Text(

              item["filename"] ??
                  "PDF File",

              style: const TextStyle(

                fontSize: 24,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              item["uploaded_at"] ?? "",
            ),

            const SizedBox(height: 25),

            const Text(

              "Summary",

              style: TextStyle(

                fontSize: 22,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              item["summary"] ?? "",
            ),

            const SizedBox(height: 25),

            const Text(

              "Changes",

              style: TextStyle(

                fontSize: 22,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            changes.isEmpty

                ? const Text(
                    "No changes detected",
                  )

                : Column(

                    children:
                        changes.map<Widget>(
                      (change) {

                        bool isAdded =
                            change["type"] ==
                                "added";

                        return Container(

                          margin:
                              const EdgeInsets.only(
                            bottom: 12,
                          ),

                          padding:
                              const EdgeInsets.all(
                            14,
                          ),

                          decoration:
                              BoxDecoration(

                            color: isAdded

                                ? const Color(
                                    0xFFC8E6C9,
                                  )

                                : const Color(
                                    0xFFFFCDD2,
                                  ),

                            borderRadius:
                                BorderRadius.circular(
                              14,
                            ),
                          ),

                          child: Text(
                            change["text"] ?? "",
                          ),
                        );
                      },
                    ).toList(),
                  ),
          ],
        ),
      ),
    );
  }
}

class AboutPage extends StatelessWidget {

  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(

        title: const Text(
          "About",
        ),
      ),

      body: const Padding(

        padding: EdgeInsets.all(16),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Text(

              "TrackTerms",

              style: TextStyle(

                fontSize: 28,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 20),

            Text(

              "TrackTerms is an AI-powered application that summarizes Terms and Conditions documents and tracks policy changes over time.",

              style: TextStyle(
                fontSize: 16,
                height: 1.5,
              ),
            ),

            SizedBox(height: 25),

            Text(

              "Technology Stack",

              style: TextStyle(

                fontSize: 22,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 15),

            Text("• Flutter"),
            Text("• Flask"),
            Text("• MongoDB"),
            Text("• Python"),
            Text("• NLP Summarization"),
          ],
        ),
      ),
    );
  }
}

class HelpPage extends StatelessWidget {

  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(

        title: const Text(
          "Help",
        ),
      ),

      body: const Padding(

        padding: EdgeInsets.all(16),

        child: Column(

          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Text(

              "How To Use",

              style: TextStyle(

                fontSize: 28,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 25),

            Text(

              "1. Upload PDF",

              style: TextStyle(

                fontSize: 20,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 10),

            Text(
              "Upload Terms and Conditions PDF documents using the Upload button.",
            ),

            SizedBox(height: 25),

            Text(

              "2. AI Summary",

              style: TextStyle(

                fontSize: 20,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 10),

            Text(
              "The application automatically generates concise summaries of uploaded documents.",
            ),

            SizedBox(height: 25),

            Text(

              "3. Change Detection",

              style: TextStyle(

                fontSize: 20,

                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 10),

            Text(
              "TrackTerms identifies added and removed policy statements between uploads.",
            ),
          ],
        ),
      ),
    );
  }
}