#include <QCoreApplication>
#include <QString>

int main(int argc, char** argv) {
    QCoreApplication app(argc, argv);
    return QString::fromLatin1("qtbase").isEmpty() ? 1 : 0;
}
