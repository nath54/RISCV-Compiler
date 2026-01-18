#include <iostream>
#include <vector>
#include <set>
#include <fstream>
#include <string>
using namespace std;

const string WHITE_SPACE = " \t\r\n";

string lireFichier(const string &fichier)
{
    ifstream fin(fichier);
    if (!fin) return "";
    string entree = "";
    fin >> noskipws;
    char c;
    fin >> c;
    while (!fin.eof())
    {
        entree += c;
        fin >> c;
    }
    return entree;
}

bool isInString(char c, const string &s)
{
    for (char v : s) if (c == v) return true;
    return false;
}

vector<string> splitString(const string &entree, vector<char> &listeSep)
{
    string mot = "";
    vector<string> mots;
    listeSep.clear();
    for (char c : entree)
    {
        if (!isalnum(c) && c != '_')
        {
            listeSep.push_back(c);
            mots.push_back(mot);
            mot = "";
        }
        else
        {
            mot += c;
        }
    }
    mots.push_back(mot);
    return mots;
}

vector<string> ajouteDollarIdFonction(const vector<string> &mots)
{
    vector<string> Nmots;
    set<string> listeIds;
    bool dernierDef = false;
    for (string mot : mots)
    {
        if (mot == "def")
        {
            dernierDef = true;
            Nmots.push_back(mot);
        }
        else if (dernierDef && mot != "")
        {
            dernierDef = false;
            listeIds.insert(mot);
            Nmots.push_back("$" + mot);
        }
        else if (listeIds.count(mot) == 0)
        {
            Nmots.push_back(mot);
        }
        else
        {
            Nmots.push_back("$" + mot);
        }
    }
    return Nmots;
}

void ecrireFichier(const string &fichier, const vector<string> &mots, const vector<char> &listeSep)
{
    ofstream fout(fichier);
    for (int i = 0; i < mots.size(); i++)
    {
        if (i != 0) fout << listeSep[i-1];
        fout << mots[i];
    }
}

int main(int argc, char** argv)
{
    if (argc != 3)
    {
        cout << "Utilisation preprocessing.cpp : ./preprocessing.cpp fichierInput fichierOutput\n";
        exit(1);
    }
    string entree = lireFichier(argv[1]);
    vector<char> listeSep;
    vector<string> mots = splitString(entree, listeSep);
    vector<string> Nmots = ajouteDollarIdFonction(mots);
    ecrireFichier(argv[2], Nmots, listeSep);
}